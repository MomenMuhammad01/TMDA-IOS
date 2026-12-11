import Foundation
import Observation
import UIKit

@MainActor
@Observable
final class ArtworkModel {
    private(set) var images = ImageConfiguration.fallback
    @ObservationIgnored private var didLoadConfiguration = false
    private let configuration: any ImageConfigurationRepository
    private let store = ArtworkStore()

    init(configuration: any ImageConfigurationRepository) {
        self.configuration = configuration
    }

    func loadConfiguration() async {
        guard !didLoadConfiguration else { return }
        didLoadConfiguration = true
        do {
            let images = try await configuration.configuration()
            try Task.checkCancellation()
            self.images = images
        } catch {
            didLoadConfiguration = false
        }
    }

    func image(primary: URL?, fallback: URL?, pixels: Int) async -> UIImage? {
        if let primary, let image = await store.image(at: primary, maxPixels: pixels) { return image }
        guard !Task.isCancelled, let fallback, fallback != primary else { return nil }
        return await store.image(at: fallback, maxPixels: pixels)
    }
}
