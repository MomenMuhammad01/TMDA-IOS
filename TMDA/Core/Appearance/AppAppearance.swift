import SwiftUI

enum AppAppearance: String, CaseIterable, Identifiable {
    case dark, light, system

    var id: Self { self }
    var nameKey: String {
        switch self {
        case .dark: "Dark"
        case .light: "Light"
        case .system: "System"
        }
    }
    var colorScheme: ColorScheme? {
        switch self {
        case .dark: .dark
        case .light: .light
        case .system: nil
        }
    }
}
