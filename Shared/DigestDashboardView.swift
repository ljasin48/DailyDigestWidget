import SwiftUI

struct DigestDashboardView: View {
    var snapshot: DigestSnapshot
    var compact: Bool = false

    var body: some View {
        VStack(alignment: .leading, spacing: compact ? 6 : 7) {
            weatherCard
            calendarCard
            HStack(alignment: .top, spacing: 6) {
                quotesCard(title: "Markets · \(snapshot.markets.first?.sessionLabel ?? "Close")", quotes: snapshot.markets)
                quotesCard(title: "Crypto · live", quotes: snapshot.crypto)
            }
            newsCard
            footer
        }
        .foregroundStyle(DigestTheme.text)
    }

    private var weatherCard: some View {
        VStack(alignment: .leading, spacing: compact ? 5 : 6) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 1) {
                    Text(snapshot.generatedAt.formatted(.dateTime.weekday(.wide)).uppercased())
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(DigestTheme.accent)
                    Text(snapshot.generatedAt.formatted(.dateTime.month(.wide).day()))
                        .font((compact ? Font.headline : Font.title3).weight(.bold))
                    if let countdown = snapshot.nextEventCountdown {
                        Text(countdown)
                            .font(.caption2)
                            .foregroundStyle(DigestTheme.label)
                            .lineLimit(1)
                    }
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 1) {
                    Text("\(Int(snapshot.weather.temperatureF.rounded()))°")
                        .font(.system(size: compact ? 24 : 28, weight: .bold))
                    Text("\(snapshot.weather.condition) · \(snapshot.placeName)")
                        .font(.caption2)
                        .foregroundStyle(DigestTheme.label)
                        .lineLimit(1)
                }
            }

            HStack(spacing: 8) {
                weatherStat("High / Low", "\(Int(snapshot.weather.highF.rounded()))° / \(Int(snapshot.weather.lowF.rounded()))°")
                if let aqi = snapshot.weather.aqi {
                    weatherStat("AQI", "\(aqi) \(snapshot.weather.aqiLabel ?? "")")
                }
                if let uv = snapshot.weather.uvIndex {
                    weatherStat("UV", String(format: "%.0f", uv.rounded()))
                }
                if let sunset = snapshot.weather.sunset {
                    weatherStat("Sunset", sunset.formatted(date: .omitted, time: .shortened))
                }
            }

            if !compact, !snapshot.weather.hourly.isEmpty {
                HStack {
                    ForEach(snapshot.weather.hourly.prefix(6)) { hour in
                        VStack(spacing: 1) {
                            Text(hour.time.formatted(.dateTime.hour(.defaultDigits(amPM: .abbreviated))))
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(DigestTheme.label)
                            Text("\(Int(hour.temperatureF.rounded()))°")
                                .font(.caption2.weight(.bold))
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
            }
        }
        .digestCard(compact: compact)
    }

    private var calendarCard: some View {
        VStack(alignment: .leading, spacing: compact ? 4 : 5) {
            HStack {
                Text("Calendar")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(DigestTheme.label)
                if snapshot.calendarIsSample {
                    Text("Sample")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(DigestTheme.accent)
                }
            }
            if snapshot.events.isEmpty {
                Text("No events today")
                    .font(.subheadline)
                    .foregroundStyle(DigestTheme.label)
            } else {
                ForEach(Array(snapshot.events.prefix(compact ? 2 : 3).enumerated()), id: \.element.id) { index, event in
                    HStack(alignment: .center, spacing: 8) {
                        RoundedRectangle(cornerRadius: 3)
                            .fill(DigestTheme.eventColors[index % DigestTheme.eventColors.count])
                            .frame(width: 4, height: compact ? 22 : 26)
                        VStack(alignment: .leading, spacing: 0) {
                            Text(event.isAllDay ? "All day" : event.start.formatted(date: .omitted, time: .shortened))
                                .font(.caption2.weight(.bold))
                                .foregroundStyle(DigestTheme.accent)
                            Text(event.title)
                                .font(.caption.weight(.semibold))
                                .lineLimit(1)
                            if !compact, let location = event.location, !location.isEmpty {
                                Text(location)
                                    .font(.caption2)
                                    .foregroundStyle(DigestTheme.label)
                                    .lineLimit(1)
                            }
                        }
                        Spacer(minLength: 0)
                    }
                }
            }
        }
        .digestCard(compact: compact)
    }

    private func quotesCard(title: String, quotes: [MarketQuote]) -> some View {
        VStack(alignment: .leading, spacing: compact ? 4 : 5) {
            Text(title)
                .font(.caption.weight(.bold))
                .foregroundStyle(DigestTheme.label)
            ForEach(quotes) { quote in
                VStack(alignment: .leading, spacing: 0) {
                    Text(quote.name)
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(DigestTheme.label)
                    Text(formatPrice(quote))
                        .font(.subheadline.weight(.bold))
                    Text(formatChange(quote))
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(quote.change >= 0 ? DigestTheme.up : DigestTheme.down)
                }
            }
        }
        .digestCard(compact: compact)
    }

    private var newsCard: some View {
        VStack(alignment: .leading, spacing: compact ? 4 : 5) {
            Text("News")
                .font(.caption.weight(.bold))
                .foregroundStyle(DigestTheme.label)
            ForEach(snapshot.headlines.prefix(compact ? 2 : 3)) { item in
                HStack(alignment: .top, spacing: 6) {
                    Circle()
                        .fill(DigestTheme.accent)
                        .frame(width: 6, height: 6)
                        .padding(.top, 4)
                    VStack(alignment: .leading, spacing: 0) {
                        Text(item.title)
                            .font(.caption.weight(.semibold))
                            .lineLimit(compact ? 1 : 2)
                        Text(newsMeta(item))
                            .font(.caption2)
                            .foregroundStyle(DigestTheme.label)
                    }
                }
            }
        }
        .digestCard(compact: compact)
    }

    private var footer: some View {
        HStack {
            Text(remindersText)
            Spacer()
            Text("Updated \(snapshot.generatedAt.formatted(date: .omitted, time: .shortened))")
        }
        .font(.caption2.weight(.semibold))
        .foregroundStyle(DigestTheme.label)
        .padding(.horizontal, 2)
    }

    private var remindersText: String {
        let suffix = snapshot.remindersAreSample ? " · sample" : ""
        let noun = snapshot.remindersDueToday == 1 ? "reminder" : "reminders"
        return "\(snapshot.remindersDueToday) \(noun) due today\(suffix)"
    }

    private func weatherStat(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(label)
                .font(.caption2.weight(.semibold))
                .foregroundStyle(DigestTheme.label)
            Text(value)
                .font(.caption2.weight(.bold))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func formatPrice(_ quote: MarketQuote) -> String {
        if quote.price >= 1000 {
            return quote.price.formatted(.number.precision(.fractionLength(quote.id.contains("GSPC") || quote.name.contains("S&P") ? 2 : 0)))
        }
        return quote.price.formatted(.number.precision(.fractionLength(2)))
    }

    private func formatChange(_ quote: MarketQuote) -> String {
        let sign = quote.change >= 0 ? "+" : "−"
        let change = abs(quote.change)
        let percent = abs(quote.changePercent)
        if quote.sessionLabel == "Live" {
            return "\(sign)\(percent.formatted(.number.precision(.fractionLength(1))))% today"
        }
        return "\(sign)\(change.formatted(.number.precision(.fractionLength(2)))) · \(percent.formatted(.number.precision(.fractionLength(2))))%"
    }

    private func newsMeta(_ item: NewsItem) -> String {
        guard let published = item.publishedAt else { return item.source }
        let minutes = Int(Date().timeIntervalSince(published) / 60)
        if minutes < 60 { return "\(item.source) · \(max(minutes, 1))m ago" }
        let hours = minutes / 60
        if hours < 24 { return "\(item.source) · \(hours)h ago" }
        return item.source
    }
}

private extension View {
    func digestCard(compact: Bool) -> some View {
        self
            .padding(compact ? 8 : 9)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(DigestTheme.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(DigestTheme.cardBorder, lineWidth: 1.5)
            )
    }
}
