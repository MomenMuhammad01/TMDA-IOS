import SwiftUI
import UIKit

enum Theater {
    static let background = adaptive(light: 0xF0F3FA, dark: 0x07080E)
    static let panel = adaptive(light: 0xFDFBFF, dark: 0x141424)
    static let edge = adaptive(light: 0xC7D3E0, dark: 0x34314C)
    static let accent = Color.accentColor
    static let secondaryAccent = adaptive(light: 0x9B2C67, dark: 0xFF8BC6)
    static let brightCyan = Color(red: 0.35, green: 0.97, blue: 0.95)
    static let hotPink = Color(red: 1, green: 0.39, blue: 0.73)
    static let ink = Color(red: 0.025, green: 0.03, blue: 0.06)
    static let nightPanel = Color(red: 0.08, green: 0.085, blue: 0.15)

    static let prism = LinearGradient(
        stops: [
            .init(color: brightCyan.opacity(0.9), location: 0),
            .init(color: brightCyan.opacity(0.18), location: 0.38),
            .init(color: hotPink.opacity(0.2), location: 0.68),
            .init(color: hotPink.opacity(0.8), location: 1)
        ],
        startPoint: .topLeading, endPoint: .bottomTrailing
    )

    static let artworkScrim = LinearGradient(
        stops: [
            .init(color: ink.opacity(0.13), location: 0),
            .init(color: .clear, location: 0.21),
            .init(color: ink.opacity(0.13), location: 0.42),
            .init(color: ink.opacity(0.9), location: 0.78),
            .init(color: ink, location: 1)
        ],
        startPoint: .top, endPoint: .bottom
    )
    static let gutter: CGFloat = 20
    static let corner: CGFloat = 20
    static let maxWidth: CGFloat = 1_100

    private static func adaptive(light: UInt32, dark: UInt32) -> Color {
        Color(uiColor: UIColor { traits in
            let color = traits.userInterfaceStyle == .dark ? dark : light
            return UIColor(
                red: CGFloat((color >> 16) & 255) / 255,
                green: CGFloat((color >> 8) & 255) / 255,
                blue: CGFloat(color & 255) / 255, alpha: 1
            )
        })
    }
}
