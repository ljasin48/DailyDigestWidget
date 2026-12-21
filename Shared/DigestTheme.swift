import SwiftUI

enum DigestTheme {
    static let background = Color(red: 0.05, green: 0.06, blue: 0.09)
    static let widgetBackground = Color(red: 0.05, green: 0.06, blue: 0.09).opacity(0.58)
    static let card = Color(red: 0.20, green: 0.23, blue: 0.31)
    static let cardBorder = Color(red: 0.52, green: 0.60, blue: 0.74)
    static let label = Color(red: 0.78, green: 0.83, blue: 0.91)
    static let text = Color(red: 0.96, green: 0.97, blue: 0.99)
    static let accent = Color(red: 0.55, green: 0.76, blue: 1.0)
    static let up = Color(red: 0.24, green: 0.81, blue: 0.48)
    static let down = Color(red: 1.0, green: 0.42, blue: 0.42)
    static let eventColors: [Color] = [
        Color(red: 0.04, green: 0.52, blue: 1.0),
        Color(red: 0.20, green: 0.78, blue: 0.35),
        Color(red: 1.0, green: 0.62, blue: 0.04),
        Color(red: 0.75, green: 0.35, blue: 0.95)
    ]

    static let weatherFill = Color(red: 0.08, green: 0.27, blue: 0.38)
    static let weatherBorder = Color(red: 0.38, green: 0.72, blue: 0.86)
    static let weatherAccent = Color(red: 0.55, green: 0.86, blue: 0.98)

    static let calendarFill = Color(red: 0.24, green: 0.16, blue: 0.38)
    static let calendarBorder = Color(red: 0.70, green: 0.56, blue: 0.92)
    static let calendarAccent = Color(red: 0.82, green: 0.70, blue: 1.0)

    static let newsFill = Color(red: 0.34, green: 0.20, blue: 0.10)
    static let newsBorder = Color(red: 0.90, green: 0.64, blue: 0.34)
    static let newsAccent = Color(red: 1.0, green: 0.76, blue: 0.42)

    static let marketUpFill = Color(red: 0.09, green: 0.28, blue: 0.18)
    static let marketUpBorder = Color(red: 0.38, green: 0.78, blue: 0.52)
    static let marketDownFill = Color(red: 0.34, green: 0.12, blue: 0.14)
    static let marketDownBorder = Color(red: 0.92, green: 0.46, blue: 0.46)

    static let cryptoUpFill = Color(red: 0.08, green: 0.26, blue: 0.24)
    static let cryptoUpBorder = Color(red: 0.36, green: 0.80, blue: 0.70)
    static let cryptoDownFill = Color(red: 0.32, green: 0.14, blue: 0.18)
    static let cryptoDownBorder = Color(red: 0.94, green: 0.52, blue: 0.58)
}

struct DigestCardStyle {
    var fill: Color
    var border: Color
    var accent: Color
}
