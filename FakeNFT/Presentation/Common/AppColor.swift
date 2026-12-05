import UIKit

enum AppColor {
    static let background = color("Background", fallback: UIColor(white: 1, alpha: 1))
    static let textPrimary = color(
        "TextPrimary",
        fallback: UIColor(red: 26 / 255, green: 27 / 255, blue: 34 / 255, alpha: 1)
    )
    static let textSecondary = color(
        "TextSecondary",
        fallback: UIColor(red: 174 / 255, green: 175 / 255, blue: 180 / 255, alpha: 1)
    )
    static let accent = color(
        "Accent",
        fallback: UIColor(red: 10 / 255, green: 132 / 255, blue: 1, alpha: 1)
    )
    static let placeholder = color("Placeholder", fallback: UIColor(white: 0.95, alpha: 1))
    static let starActive = color(
        "StarActive",
        fallback: UIColor(red: 254 / 255, green: 191 / 255, blue: 14 / 255, alpha: 1)
    )

    private static func color(_ name: String, fallback: UIColor) -> UIColor {
        UIColor(named: name) ?? fallback
    }
}
