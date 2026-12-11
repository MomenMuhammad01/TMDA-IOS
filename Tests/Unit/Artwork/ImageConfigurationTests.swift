import Foundation
import Testing
@testable import TMDA

struct ImageConfigurationTests {
    @Test func imagesUseAllowedHostAndRejectExternalPaths() {
        let configuration = ImageConfiguration.fallback
        let image = configuration.url(for: "/cover.jpg", kind: .poster, pixels: 430)
        #expect(image?.absoluteString == "https://image.tmdb.org/t/p/w500/cover.jpg")
        #expect(configuration.url(for: "/../file.jpg", kind: .poster, pixels: 430) == nil)
        #expect(configuration.url(for: "//external.test/p.jpg", kind: .poster, pixels: 430) == nil)
    }
}
