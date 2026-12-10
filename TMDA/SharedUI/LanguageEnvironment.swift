import SwiftUI

extension AppLanguage {
    var direction: LayoutDirection { self == .arabic ? .rightToLeft : .leftToRight }
}

extension EnvironmentValues {
    @Entry var appLanguage: AppLanguage = .systemDefault
}
