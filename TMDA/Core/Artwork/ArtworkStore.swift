import Foundation
import ImageIO
import UIKit

actor ArtworkStore {
    private let session: URLSession
    private let images = NSCache<NSURL, UIImage>()
    private var pending: [URL: Task<UIImage?, Never>] = [:]

    init() {
        let config = URLSessionConfiguration.default
        config.urlCache = URLCache(memoryCapacity: 16 * 1024 * 1024, diskCapacity: 96 * 1024 * 1024)
        config.timeoutIntervalForRequest = 20
        config.httpShouldSetCookies = false
        session = URLSession(configuration: config)
        images.totalCostLimit = 48 * 1024 * 1024
    }

    func image(at url: URL, maxPixels: Int) async -> UIImage? {
        // Quantize by requested render budget, since distinct views can use the same CDN size.
        let bucket = max(160, min(1536, ((maxPixels + 127) / 128) * 128))
        let key = url.appending(queryItems: [URLQueryItem(name: "renderPixels", value: String(bucket))])
        if let cached = images.object(forKey: key as NSURL) { return cached }
        if let pending = pending[key] { return await pending.value }

        let task = Task {
            guard let (data, response) = try? await session.data(from: url),
                  let status = (response as? HTTPURLResponse)?.statusCode, (200..<300).contains(status),
                  let source = CGImageSourceCreateWithData(data as CFData, nil),
                  let image = CGImageSourceCreateThumbnailAtIndex(source, 0, [
                      kCGImageSourceCreateThumbnailFromImageAlways: true,
                      kCGImageSourceCreateThumbnailWithTransform: true,
                      kCGImageSourceShouldCacheImmediately: true,
                      kCGImageSourceThumbnailMaxPixelSize: bucket
                  ] as CFDictionary) else { return nil as UIImage? }
            let decoded = UIImage(cgImage: image)
            images.setObject(decoded, forKey: key as NSURL, cost: image.bytesPerRow * image.height)
            return decoded
        }
        pending[key] = task
        let result = await task.value
        pending[key] = nil
        return result
    }
}
