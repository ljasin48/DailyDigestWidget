import Foundation

enum DigestConfig {
    static let appGroupID = "group.com.ljasin.DailyDigest"
    static let cacheKey = "digest.snapshot"
    static let defaultLatitude = 40.7128
    static let defaultLongitude = -74.0060
    static let defaultPlaceName = "New York"
}

struct DigestSnapshot: Codable, Hashable {
    var generatedAt: Date
    var placeName: String
    var weather: WeatherSnapshot
    var events: [CalendarItem]
    var remindersDueToday: Int
    var headlines: [NewsItem]
    var markets: [MarketQuote]
    var crypto: [MarketQuote]
    var calendarIsSample: Bool
    var remindersAreSample: Bool
    var dataNotes: [String]

    var nextEvent: CalendarItem? {
        let now = Date()
        return events.first(where: { $0.end >= now })
    }

    var nextEventCountdown: String? {
        guard let event = nextEvent else { return events.isEmpty ? nil : "No more events today" }
        let seconds = event.start.timeIntervalSinceNow
        if seconds <= 0 { return "\(event.title) · now" }
        let minutes = Int(seconds / 60)
        if minutes < 60 { return "\(event.title) in \(minutes) min" }
        let hours = minutes / 60
        let remain = minutes % 60
        if remain == 0 { return "\(event.title) in \(hours) hr" }
        return "\(event.title) in \(hours) hr \(remain) min"
    }
}

struct WeatherSnapshot: Codable, Hashable {
    var temperatureF: Double
    var apparentF: Double
    var condition: String
    var highF: Double
    var lowF: Double
    var aqi: Int?
    var aqiLabel: String?
    var uvIndex: Double?
    var sunset: Date?
    var hourly: [HourlyForecast]
}

struct HourlyForecast: Codable, Hashable, Identifiable {
    var id: Date { time }
    var time: Date
    var temperatureF: Double
}

struct CalendarItem: Codable, Hashable, Identifiable {
    var id: String
    var title: String
    var location: String?
    var start: Date
    var end: Date
    var isAllDay: Bool
}

struct NewsItem: Codable, Hashable, Identifiable {
    var id: String
    var title: String
    var source: String
    var publishedAt: Date?
}

struct MarketQuote: Codable, Hashable, Identifiable {
    var id: String
    var name: String
    var price: Double
    var change: Double
    var changePercent: Double
    var sessionLabel: String
}

enum WeatherCode {
    static func description(for code: Int) -> String {
        switch code {
        case 0: return "Clear"
        case 1: return "Mainly clear"
        case 2: return "Partly cloudy"
        case 3: return "Overcast"
        case 45, 48: return "Fog"
        case 51, 53, 55: return "Drizzle"
        case 61, 63, 65: return "Rain"
        case 71, 73, 75: return "Snow"
        case 80, 81, 82: return "Rain showers"
        case 95, 96, 99: return "Thunderstorm"
        default: return "Mixed conditions"
        }
    }
}

enum AQILabel {
    static func text(for aqi: Int) -> String {
        switch aqi {
        case ...50: return "Good"
        case 51...100: return "Moderate"
        case 101...150: return "Unhealthy for some"
        case 151...200: return "Unhealthy"
        case 201...300: return "Very unhealthy"
        default: return "Hazardous"
        }
    }
}
