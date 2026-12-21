import Foundation
import EventKit

actor DigestFetcher {
    static let shared = DigestFetcher()

    private let session: URLSession = {
        let config = URLSessionConfiguration.ephemeral
        config.timeoutIntervalForRequest = 15
        config.httpAdditionalHeaders = ["User-Agent": "DailyDigest/1.0"]
        return URLSession(configuration: config)
    }()

    func refresh() async -> DigestSnapshot {
        let place = await DigestLocationProvider.shared.currentPlace()
        async let weather = fetchWeather(for: place)
        async let news = fetchNews()
        async let markets = fetchMarkets()
        async let crypto = fetchCrypto()
        let calendar = fetchCalendar()
        let reminders = fetchReminders()

        var notes: [String] = []
        let weatherValue: WeatherSnapshot
        if place == nil {
            weatherValue = await weather ?? DigestStore.load()?.weather ?? SampleDigest.snapshot().weather
            notes.append("Location access needed for local weather.")
        } else if let liveWeather = await weather {
            weatherValue = liveWeather
        } else {
            weatherValue = DigestStore.load()?.weather ?? SampleDigest.snapshot().weather
            notes.append("Weather unavailable; showing sample weather.")
        }

        let newsValue = await news
        let headlines = newsValue.isEmpty ? SampleDigest.snapshot().headlines : newsValue
        if newsValue.isEmpty { notes.append("News unavailable; showing sample headlines.") }

        let marketValue = await markets
        let marketQuotes = marketValue.isEmpty ? SampleDigest.snapshot().markets : marketValue
        if marketValue.isEmpty { notes.append("Markets unavailable; showing sample quotes.") }

        let cryptoValue = await crypto
        let cryptoQuotes = cryptoValue.isEmpty ? SampleDigest.snapshot().crypto : cryptoValue
        if cryptoValue.isEmpty { notes.append("Crypto unavailable; showing sample quotes.") }

        if calendar.isSample { notes.append("Calendar access not granted; showing sample events.") }
        if reminders.isSample { notes.append("Reminders access not granted; showing sample count.") }

        let snapshot = DigestSnapshot(
            generatedAt: Date(),
            placeName: place?.name ?? DigestConfig.unknownPlaceName,
            weather: weatherValue,
            events: calendar.items,
            remindersDueToday: reminders.count,
            headlines: Array(headlines.prefix(3)),
            markets: marketQuotes,
            crypto: cryptoQuotes,
            calendarIsSample: calendar.isSample,
            remindersAreSample: reminders.isSample,
            dataNotes: notes
        )
        DigestStore.save(snapshot)
        return snapshot
    }

    private func fetchWeather(for place: DigestPlace?) async -> WeatherSnapshot? {
        guard let place else { return nil }
        let lat = place.latitude
        let lon = place.longitude
        let weatherURL = URL(string: "https://api.open-meteo.com/v1/forecast?latitude=\(lat)&longitude=\(lon)&current=temperature_2m,weather_code,apparent_temperature&hourly=temperature_2m&daily=temperature_2m_max,temperature_2m_min,uv_index_max,sunset&timezone=auto&forecast_days=2&temperature_unit=fahrenheit")!
        let aqiURL = URL(string: "https://air-quality-api.open-meteo.com/v1/air-quality?latitude=\(lat)&longitude=\(lon)&current=us_aqi&timezone=auto")!

        do {
            let weather: OpenMeteoForecast = try await get(weatherURL)
            let aqiResponse: OpenMeteoAQI? = try? await get(aqiURL)
            let local = DateFormatter()
            local.locale = Locale(identifier: "en_US_POSIX")
            local.timeZone = TimeZone(identifier: weather.timezone ?? place.timeZoneIdentifier) ?? .current
            local.dateFormat = "yyyy-MM-dd'T'HH:mm"

            let now = Date()
            var hourly: [HourlyForecast] = []
            for (timeString, temp) in zip(weather.hourly.time, weather.hourly.temperature_2m) {
                guard let time = local.date(from: timeString), time >= now.addingTimeInterval(-1800) else { continue }
                hourly.append(HourlyForecast(time: time, temperatureF: temp))
                if hourly.count == 6 { break }
            }

            let sunset = weather.daily.sunset.first.flatMap { local.date(from: $0) }
            let aqi = aqiResponse?.current.us_aqi
            return WeatherSnapshot(
                temperatureF: weather.current.temperature_2m,
                apparentF: weather.current.apparent_temperature,
                condition: WeatherCode.description(for: weather.current.weather_code),
                highF: weather.daily.temperature_2m_max.first ?? weather.current.temperature_2m,
                lowF: weather.daily.temperature_2m_min.first ?? weather.current.temperature_2m,
                aqi: aqi,
                aqiLabel: aqi.map(AQILabel.text(for:)),
                uvIndex: weather.daily.uv_index_max.first,
                sunset: sunset,
                hourly: hourly
            )
        } catch {
            return nil
        }
    }

    private func fetchNews() async -> [NewsItem] {
        guard let url = URL(string: "https://feeds.npr.org/1001/rss.xml") else { return [] }
        do {
            let (data, _) = try await session.data(from: url)
            return RSSParser.parse(data: data, source: "NPR")
        } catch {
            return []
        }
    }

    private func fetchMarkets() async -> [MarketQuote] {
        async let dow = fetchYahoo(symbol: "^DJI", name: "DOW")
        async let spx = fetchYahoo(symbol: "^GSPC", name: "S&P 500")
        return [await dow, await spx].compactMap { $0 }
    }

    private func fetchYahoo(symbol: String, name: String) async -> MarketQuote? {
        let encoded = symbol.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? symbol
        guard let url = URL(string: "https://query1.finance.yahoo.com/v8/finance/chart/\(encoded)?interval=1d&range=5d") else { return nil }
        do {
            let chart: YahooChart = try await get(url)
            guard let result = chart.chart.result?.first else { return nil }
            let closes = result.indicators.quote.first?.close?.compactMap { $0 } ?? []
            guard let last = closes.last else { return nil }
            let previous = closes.dropLast().last ?? last
            let change = last - previous
            let percent = previous == 0 ? 0 : (change / previous) * 100
            let session = marketSessionLabel(for: Date(timeIntervalSince1970: TimeInterval(result.meta.regularMarketTime ?? 0)))
            return MarketQuote(id: symbol, name: name, price: last, change: change, changePercent: percent, sessionLabel: session)
        } catch {
            return nil
        }
    }

    private func fetchCrypto() async -> [MarketQuote] {
        guard let url = URL(string: "https://api.coingecko.com/api/v3/simple/price?ids=bitcoin,ethereum&vs_currencies=usd&include_24hr_change=true") else { return [] }
        do {
            let prices: [String: CoinGeckoPrice] = try await get(url)
            return [
                quote(id: "bitcoin", name: "Bitcoin", payload: prices["bitcoin"]),
                quote(id: "ethereum", name: "Ethereum", payload: prices["ethereum"])
            ].compactMap { $0 }
        } catch {
            return []
        }
    }

    private func quote(id: String, name: String, payload: CoinGeckoPrice?) -> MarketQuote? {
        guard let payload else { return nil }
        let percent = payload.usd_24h_change ?? 0
        let change = payload.usd * (percent / 100)
        return MarketQuote(id: id, name: name, price: payload.usd, change: change, changePercent: percent, sessionLabel: "Live")
    }

    private func fetchCalendar() -> (items: [CalendarItem], isSample: Bool) {
        let store = EKEventStore()
        let status = EKEventStore.authorizationStatus(for: .event)
        let allowed: Bool
        if #available(iOS 17.0, *) {
            allowed = status == .fullAccess
        } else {
            allowed = status == .authorized
        }
        guard allowed else { return (SampleDigest.snapshot().events, true) }

        let start = Calendar.current.startOfDay(for: Date())
        let end = Calendar.current.date(byAdding: .day, value: 1, to: start) ?? Date()
        let predicate = store.predicateForEvents(withStart: start, end: end, calendars: nil)
        let items = store.events(matching: predicate)
            .sorted { $0.startDate < $1.startDate }
            .prefix(4)
            .map {
                CalendarItem(
                    id: $0.eventIdentifier ?? UUID().uuidString,
                    title: $0.title ?? "Event",
                    location: $0.location,
                    start: $0.startDate,
                    end: $0.endDate,
                    isAllDay: $0.isAllDay
                )
            }
        return (Array(items), false)
    }

    private func fetchReminders() -> (count: Int, isSample: Bool) {
        let store = EKEventStore()
        let status = EKEventStore.authorizationStatus(for: .reminder)
        let allowed: Bool
        if #available(iOS 17.0, *) {
            allowed = status == .fullAccess
        } else {
            allowed = status == .authorized
        }
        guard allowed else { return (SampleDigest.snapshot().remindersDueToday, true) }

        let semaphore = DispatchSemaphore(value: 0)
        var count = 0
        let predicate = store.predicateForIncompleteReminders(withDueDateStarting: nil, ending: endOfToday(), calendars: nil)
        store.fetchReminders(matching: predicate) { reminders in
            count = reminders?.count ?? 0
            semaphore.signal()
        }
        _ = semaphore.wait(timeout: .now() + 2)
        return (count, false)
    }

    private func endOfToday() -> Date {
        let start = Calendar.current.startOfDay(for: Date())
        return Calendar.current.date(byAdding: DateComponents(day: 1, second: -1), to: start) ?? Date()
    }

    private func marketSessionLabel(for date: Date) -> String {
        let calendar = Calendar.current
        if calendar.isDateInToday(date) {
            let hour = calendar.component(.hour, from: Date())
            return (hour >= 9 && hour < 16) ? "Live" : "Today close"
        }
        let formatter = DateFormatter()
        formatter.dateFormat = "EEE close"
        return formatter.string(from: date)
    }

    private func get<T: Decodable>(_ url: URL) async throws -> T {
        let (data, response) = try await session.data(from: url)
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            throw URLError(.badServerResponse)
        }
        return try JSONDecoder().decode(T.self, from: data)
    }
}

private struct OpenMeteoForecast: Decodable {
    struct Current: Decodable {
        var temperature_2m: Double
        var apparent_temperature: Double
        var weather_code: Int
    }
    struct Hourly: Decodable {
        var time: [String]
        var temperature_2m: [Double]
    }
    struct Daily: Decodable {
        var temperature_2m_max: [Double]
        var temperature_2m_min: [Double]
        var uv_index_max: [Double]
        var sunset: [String]
    }
    var current: Current
    var hourly: Hourly
    var daily: Daily
    var timezone: String?
}

private struct OpenMeteoAQI: Decodable {
    struct Current: Decodable { var us_aqi: Int }
    var current: Current
}

private struct YahooChart: Decodable {
    struct Chart: Decodable { var result: [Result]? }
    struct Result: Decodable {
        var meta: Meta
        var indicators: Indicators
    }
    struct Meta: Decodable { var regularMarketTime: Int? }
    struct Indicators: Decodable { var quote: [Quote] }
    struct Quote: Decodable { var close: [Double?]? }
    var chart: Chart
}

private struct CoinGeckoPrice: Decodable {
    var usd: Double
    var usd_24h_change: Double?
}

enum RSSParser {
    static func parse(data: Data, source: String) -> [NewsItem] {
        let parser = XMLParser(data: data)
        let delegate = RSSDelegate(source: source)
        parser.delegate = delegate
        parser.parse()
        return Array(delegate.items.prefix(5))
    }
}

private final class RSSDelegate: NSObject, XMLParserDelegate {
    let source: String
    var items: [NewsItem] = []
    private var currentElement = ""
    private var title = ""
    private var pubDate = ""
    private var insideItem = false

    init(source: String) { self.source = source }

    func parser(_ parser: XMLParser, didStartElement elementName: String, namespaceURI: String?, qualifiedName qName: String?, attributes attributeDict: [String: String] = [:]) {
        currentElement = elementName
        if elementName == "item" {
            insideItem = true
            title = ""
            pubDate = ""
        }
    }

    func parser(_ parser: XMLParser, foundCharacters string: String) {
        guard insideItem else { return }
        if currentElement == "title" { title += string }
        if currentElement == "pubDate" { pubDate += string }
    }

    func parser(_ parser: XMLParser, didEndElement elementName: String, namespaceURI: String?, qualifiedName qName: String?) {
        if elementName == "item" {
            let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
            if !trimmed.isEmpty {
                items.append(NewsItem(id: trimmed, title: trimmed, source: source, publishedAt: parseDate(pubDate)))
            }
            insideItem = false
        }
        currentElement = ""
    }

    private func parseDate(_ value: String) -> Date? {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "EEE, dd MMM yyyy HH:mm:ss Z"
        return formatter.date(from: value.trimmingCharacters(in: .whitespacesAndNewlines))
    }
}
