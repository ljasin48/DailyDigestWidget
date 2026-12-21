import Foundation

enum SampleDigest {
    static func snapshot(now: Date = Date()) -> DigestSnapshot {
        let calendar = Calendar.current
        let startOfDay = calendar.startOfDay(for: now)

        func at(hour: Int, minute: Int) -> Date {
            calendar.date(bySettingHour: hour, minute: minute, second: 0, of: startOfDay) ?? now
        }

        let hourly: [HourlyForecast] = (0..<6).compactMap { offset in
            guard let time = calendar.date(byAdding: .hour, value: offset, to: now) else { return nil }
            return HourlyForecast(time: time, temperatureF: 41 - Double(offset) * 0.4)
        }

        return DigestSnapshot(
            generatedAt: now,
            placeName: DigestConfig.defaultPlaceName,
            weather: WeatherSnapshot(
                temperatureF: 41,
                apparentF: 33,
                condition: "Mainly clear",
                highF: 44,
                lowF: 29,
                aqi: 60,
                aqiLabel: "Moderate",
                uvIndex: 2.4,
                sunset: at(hour: 16, minute: 31),
                hourly: hourly
            ),
            events: [
                CalendarItem(id: "sample-1", title: "Brunch with Maya", location: "Cafe Lalo", start: at(hour: 10, minute: 0), end: at(hour: 11, minute: 30), isAllDay: false),
                CalendarItem(id: "sample-2", title: "Holiday grocery run", location: "Union Market", start: at(hour: 13, minute: 30), end: at(hour: 14, minute: 30), isAllDay: false),
                CalendarItem(id: "sample-3", title: "Call with parents", location: "FaceTime", start: at(hour: 18, minute: 0), end: at(hour: 18, minute: 45), isAllDay: false)
            ],
            remindersDueToday: 3,
            headlines: [
                NewsItem(id: "n1", title: "Many Americans balk at AI in a new poll", source: "NPR", publishedAt: now.addingTimeInterval(-3 * 3600)),
                NewsItem(id: "n2", title: "Senate burns the midnight oil in last gasp of 119th Congress", source: "NPR", publishedAt: now.addingTimeInterval(-12 * 3600)),
                NewsItem(id: "n3", title: "Life Kit's Guide to Trying Again", source: "NPR", publishedAt: now.addingTimeInterval(-10 * 3600))
            ],
            markets: [
                MarketQuote(id: "dji", name: "DOW", price: 49574.63, change: 600.84, changePercent: 1.23, sessionLabel: "Fri close"),
                MarketQuote(id: "gspc", name: "S&P 500", price: 7301.33, change: 104.73, changePercent: 1.46, sessionLabel: "Fri close")
            ],
            crypto: [
                MarketQuote(id: "btc", name: "Bitcoin", price: 45731, change: -622, changePercent: -1.34, sessionLabel: "Live"),
                MarketQuote(id: "eth", name: "Ethereum", price: 1509.04, change: -32.4, changePercent: -2.10, sessionLabel: "Live")
            ],
            calendarIsSample: true,
            remindersAreSample: true,
            dataNotes: ["Sample calendar and reminders until access is granted."]
        )
    }
}
