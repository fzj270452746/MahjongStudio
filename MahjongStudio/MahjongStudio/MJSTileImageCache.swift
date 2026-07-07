//
//  MJSTileImageCache.swift
//  MahjongStudio
//
//  Showing hundreds of tiles at once (home showcase, gallery) would be far
//  too expensive if every one re-ran the nine-layer CoreGraphics renderer on
//  each redraw. Instead we rasterize each of the 34 tile faces ONCE per size
//  bucket into a UIImage and hand those out. The renderer stays the single
//  source of truth — this is purely a cache in front of it.
//
//  Fully offline, no asset files: every image is produced from MJSTileRenderer.
//

import UIKit

final class MJSTileImageCache {

    static let shared = MJSTileImageCache()
    private init() {
        // Drop the cache under memory pressure; it rebuilds lazily.
        NotificationCenter.default.addObserver(
            self, selector: #selector(purge),
            name: UIApplication.didReceiveMemoryWarningNotification, object: nil)
    }

    private var store: [String: UIImage] = [:]
    private let lock = NSLock()

    /// Aspect ratio of a full tile node (face + 3D thickness).
    static var aspect: CGFloat {
        MJSTileRenderer.nodeSize.height / MJSTileRenderer.nodeSize.width
    }

    /// Returns a cached tile image whose WIDTH is `width` points. Height is
    /// derived from the renderer's node aspect ratio. Rendered at screen scale.
    func image(for type: MJSTileType, width: CGFloat) -> UIImage {
        // Bucket widths to a 2pt grid so minor layout differences reuse images.
        let bucket = max(8, (width / 2).rounded() * 2)
        let key = "\(type.rawValue)@\(Int(bucket))"

        lock.lock()
        if let cached = store[key] {
            lock.unlock()
            return cached
        }
        lock.unlock()

        let image = render(type, width: bucket)

        lock.lock()
        store[key] = image
        lock.unlock()
        return image
    }

    private func render(_ type: MJSTileType, width: CGFloat) -> UIImage {
        let size = CGSize(width: width, height: width * MJSTileImageCache.aspect)
        let format = UIGraphicsImageRendererFormat.preferred()
        format.opaque = false
        let renderer = UIGraphicsImageRenderer(size: size, format: format)
        return renderer.image { context in
            MJSTileRenderer.draw(type, in: context.cgContext,
                                 bounds: CGRect(origin: .zero, size: size),
                                 elevation: 0)
        }
    }

    @objc private func purge() {
        lock.lock()
        store.removeAll(keepingCapacity: false)
        lock.unlock()
    }
}
