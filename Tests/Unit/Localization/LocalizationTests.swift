import SwiftUI
import Testing
@testable import TMDA

struct LocalizationTests {
    @Test func localizationUsesArabicCatalogAndCountVariants() {
        #expect(AppLanguage.arabic.text("Continue as Guest") == "متابعة كضيف")
        #expect(AppLanguage.arabic.direction == .rightToLeft)
        #expect(AppLanguage.english.direction == .leftToRight)
        #expect(AppLanguage.english.episodes(1) == "1 episode")
        #expect(AppLanguage.arabic.episodes(2) == "حلقتان")
        #expect(AppLanguage.arabic.episodes(7).hasSuffix("حلقات"))
        #expect(AppLanguage.arabic.season(2).hasPrefix("الموسم"))
    }
}
