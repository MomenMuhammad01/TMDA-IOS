import Foundation
import ImageIO
import UIKit

actor ArtworkStore {
    private typealias Consumer = CheckedContinuation<UIImage?, Never>

    private struct Key: Equatable {
        let url: URL
        let id = UUID()
    }

    private struct Download {
        let key: Key
        var consumers: [Int: [UUID: Consumer]] = [:]
        var task: Task<Void, Never>?
    }

    private let session: URLSession
    private let images = NSCache<NSURL, UIImage>()
    private let maxDownloads: Int
    private var downloads: [URL: Download] = [:]
    private var queue: [Key] = []
    private var active = 0

    init(session: URLSession? = nil, maxDownloads: Int = 6) {
        if let session {
            self.session = session
        } else {
            let config = URLSessionConfiguration.default
            config.urlCache = URLCache(memoryCapacity: 16 * 1024 * 1024, diskCapacity: 96 * 1024 * 1024)
            config.timeoutIntervalForRequest = 20
            config.httpShouldSetCookies = false
            self.session = URLSession(configuration: config)
        }
        self.maxDownloads = max(1, maxDownloads)
        images.totalCostLimit = 48 * 1024 * 1024
    }

    nonisolated static func renderBucket(_ pixels: Int) -> Int {
        let clamped = min(1536, max(1, pixels))
        return max(160, ((clamped + 127) / 128) * 128)
    }

    func image(at url: URL, maxPixels: Int) async -> UIImage? {
        let pixels = Self.renderBucket(maxPixels)
        let consumer = UUID()
        let cacheKey = cacheKey(url, pixels)
        return await withTaskCancellationHandler {
            await withCheckedContinuation { continuation in
                guard !Task.isCancelled else {
                    continuation.resume(returning: nil)
                    return
                }
                if let image = images.object(forKey: cacheKey) {
                    continuation.resume(returning: image)
                    return
                }
                if downloads[url] == nil {
                    let key = Key(url: url)
                    downloads[url] = Download(key: key)
                    queue.append(key)
                }
                downloads[url]?.consumers[pixels, default: [:]][consumer] = continuation
                startQueuedDownloads()
            }
        } onCancel: {
            Task { await self.cancel(url, pixels: pixels, consumer: consumer) }
        }
    }

    private func cancel(_ url: URL, pixels: Int, consumer: UUID) {
        guard var download = downloads[url],
              let continuation = download.consumers[pixels]?.removeValue(forKey: consumer) else { return }
        continuation.resume(returning: nil)
        if download.consumers[pixels]?.isEmpty == true { download.consumers[pixels] = nil }
        if download.consumers.isEmpty {
            downloads[url] = nil
            queue.removeAll { $0 == download.key }
            download.task?.cancel()
        } else {
            downloads[url] = download
        }
    }

    private func startQueuedDownloads() {
        while active < maxDownloads, !queue.isEmpty {
            let key = queue.removeFirst()
            active += 1
            downloads[key.url]?.task = Task { await run(key) }
        }
    }

    private func run(_ key: Key) async {
        defer {
            if let download = downloads[key.url], download.key == key {
                downloads[key.url] = nil
                for consumers in download.consumers.values {
                    for continuation in consumers.values { continuation.resume(returning: nil) }
                }
            }
            active -= 1
            startQueuedDownloads()
        }

        guard !Task.isCancelled,
              let (data, response) = try? await session.data(from: key.url),
              let status = (response as? HTTPURLResponse)?.statusCode, (200..<300).contains(status) else { return }

        // Use the same bytes for every outstanding render variant of this URL.
        while !Task.isCancelled, downloads[key.url]?.key == key,
              let pixels = downloads[key.url]?.consumers.keys.min() {
            let decode = Task.detached(priority: Task.currentPriority) { Self.decode(data, pixels: pixels) }
            let image = await withTaskCancellationHandler {
                await decode.value
            } onCancel: {
                decode.cancel()
            }
            guard !Task.isCancelled, downloads[key.url]?.key == key else { return }
            if let image, let cgImage = image.cgImage {
                images.setObject(image, forKey: cacheKey(key.url, pixels), cost: cgImage.bytesPerRow * cgImage.height)
            }
            if let consumers = downloads[key.url]?.consumers.removeValue(forKey: pixels) {
                for continuation in consumers.values { continuation.resume(returning: image) }
            }
        }
    }

    private func cacheKey(_ url: URL, _ pixels: Int) -> NSURL {
        url.appending(queryItems: [URLQueryItem(name: "renderPixels", value: String(pixels))]) as NSURL
    }

    private nonisolated static func decode(_ data: Data, pixels: Int) -> UIImage? {
        guard !Task.isCancelled, let source = CGImageSourceCreateWithData(data as CFData, nil),
              let image = CGImageSourceCreateThumbnailAtIndex(source, 0, [
                  kCGImageSourceCreateThumbnailFromImageAlways: true,
                  kCGImageSourceCreateThumbnailWithTransform: true,
                  kCGImageSourceShouldCacheImmediately: true,
                  kCGImageSourceThumbnailMaxPixelSize: pixels
              ] as CFDictionary) else { return nil }
        return UIImage(cgImage: image)
    }
}
