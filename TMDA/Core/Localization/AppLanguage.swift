import Foundation

enum AppLanguage: String, CaseIterable, Identifiable, Sendable {
    case english = "en"
    case arabic = "ar"

    var id: String { rawValue }
    var nativeName: String { self == .english ? "English" : "العربية" }
    var locale: Locale { Locale(identifier: rawValue) }
    var apiCode: String { self == .arabic ? "ar-SA" : "en-US" }

    static var systemDefault: Self {
        Bundle.preferredLocalizations(from: allCases.map(\.rawValue)).first
            .flatMap(Self.init(rawValue:)) ?? .english
    }

    private var bundle: Bundle {
        Bundle.main.url(forResource: rawValue, withExtension: "lproj")
            .flatMap(Bundle.init(url:)) ?? .main
    }

    func text(_ key: String) -> String {
        String(localized: String.LocalizationValue(key), bundle: bundle, locale: locale)
    }

    func episodes(_ count: Int) -> String {
        String(localized: "\(count) episodes", bundle: bundle, locale: locale)
    }

    func season(_ number: Int) -> String {
        String(localized: "Season \(number)", bundle: bundle, locale: locale)
    }

    func episode(_ number: Int) -> String {
        String(localized: "Episode \(number)", bundle: bundle, locale: locale)
    }

    func number(_ value: Int) -> String {
        value.formatted(.number.grouping(.never).locale(locale))
    }

    func date(_ value: String?) -> String? {
        guard let value, let date = try? Date(value, strategy: .iso8601.year().month().day().dateSeparator(.dash))
        else { return nil }
        return date.formatted(.dateTime.year().month(.abbreviated).day().locale(locale).timeZone(.omitted))
    }
}
