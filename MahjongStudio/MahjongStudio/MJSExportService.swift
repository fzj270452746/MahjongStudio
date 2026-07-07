//
//  MJSExportService.swift
//  MahjongStudio
//
//  Renders the current canvas content to a high-resolution image, keeping
//  the requested background, and saves it to the photo library. Drawing is
//  done off-screen via UIGraphicsImageRenderer at a configurable scale so
//  tiles (being vector) stay crisp.
//

import UIKit
import Photos

final class MJSExportService {

    static let shared = MJSExportService()
    private init() {}

    enum ExportError: Error { case noContent, permissionDenied, saveFailed }

    /// Computes the tight bounding box (in canvas coords) of all tiles,
    /// padded, for export framing.
    func contentBounds(of tiles: [MJSPlacedTile], padding: CGFloat = 48) -> CGRect? {
        guard !tiles.isEmpty else { return nil }
        let size = MJSTileRenderer.nodeSize
        var minX = CGFloat.greatestFiniteMagnitude, minY = CGFloat.greatestFiniteMagnitude
        var maxX = -CGFloat.greatestFiniteMagnitude, maxY = -CGFloat.greatestFiniteMagnitude
        for t in tiles {
            minX = min(minX, t.center.x - size.width / 2)
            minY = min(minY, t.center.y - size.height / 2)
            maxX = max(maxX, t.center.x + size.width / 2)
            maxY = max(maxY, t.center.y + size.height / 2)
        }
        return CGRect(x: minX - padding, y: minY - padding,
                      width: (maxX - minX) + padding * 2,
                      height: (maxY - minY) + padding * 2)
    }

    /// Produces the export image. `scale` multiplies resolution (e.g. 3x).
    func renderImage(tiles: [MJSPlacedTile],
                     includeBackground: Bool,
                     scale: CGFloat = 3.0) -> UIImage? {
        guard let bounds = contentBounds(of: tiles) else { return nil }

        let format = UIGraphicsImageRendererFormat()
        format.scale = scale
        format.opaque = includeBackground
        let renderer = UIGraphicsImageRenderer(size: bounds.size, format: format)

        let sorted = tiles.sorted { $0.z < $1.z }
        return renderer.image { rendererCtx in
            let ctx = rendererCtx.cgContext

            if includeBackground {
                drawBackground(in: ctx, size: bounds.size)
            }

            // Translate so canvas-space origin maps into the cropped image.
            ctx.translateBy(x: -bounds.minX, y: -bounds.minY)

            let nodeSize = MJSTileRenderer.nodeSize
            for tile in sorted {
                let rect = CGRect(x: tile.center.x - nodeSize.width / 2,
                                  y: tile.center.y - nodeSize.height / 2,
                                  width: nodeSize.width,
                                  height: nodeSize.height)
                ctx.saveGState()
                if tile.rotation != 0 {
                    ctx.translateBy(x: tile.center.x, y: tile.center.y)
                    ctx.rotate(by: tile.rotation)
                    ctx.translateBy(x: -tile.center.x, y: -tile.center.y)
                }
                MJSTileRenderer.draw(tile.type, in: ctx, bounds: rect, elevation: 0)
                ctx.restoreGState()
            }
        }
    }

    /// Mirrors the app's gradient backdrop for exported images.
    private func drawBackground(in ctx: CGContext, size: CGSize) {
        let rect = CGRect(origin: .zero, size: size)
        let colors = [MJSTheme.backgroundTop.cgColor,
                      MJSTheme.backgroundMid.cgColor,
                      MJSTheme.backgroundBottom.cgColor]
        if let grad = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                                 colors: colors as CFArray, locations: [0, 0.5, 1]) {
            ctx.drawLinearGradient(grad,
                                   start: .zero,
                                   end: CGPoint(x: size.width, y: size.height),
                                   options: [])
        }
        // Soft jade glow blob top-left.
        let blobColors = [MJSTheme.jade.withAlphaComponent(0.25).cgColor,
                          MJSTheme.jade.withAlphaComponent(0).cgColor]
        if let blob = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                                 colors: blobColors as CFArray, locations: [0, 1]) {
            let c = CGPoint(x: size.width * 0.2, y: size.height * 0.18)
            ctx.drawRadialGradient(blob, startCenter: c, startRadius: 0,
                                   endCenter: c, endRadius: size.width * 0.6, options: [])
        }
        _ = rect
    }

    /// Saves an image to the user's photo library, requesting add-only
    /// permission first.
    func saveToPhotoLibrary(_ image: UIImage, completion: @escaping (Result<Void, ExportError>) -> Void) {
        let handler: (Bool) -> Void = { granted in
            guard granted else {
                DispatchQueue.main.async { completion(.failure(.permissionDenied)) }
                return
            }
            PHPhotoLibrary.shared().performChanges {
                PHAssetChangeRequest.creationRequestForAsset(from: image)
            } completionHandler: { success, _ in
                DispatchQueue.main.async {
                    completion(success ? .success(()) : .failure(.saveFailed))
                }
            }
        }

        if #available(iOS 14, *) {
            PHPhotoLibrary.requestAuthorization(for: .addOnly) { status in
                handler(status == .authorized || status == .limited)
            }
        } else {
            PHPhotoLibrary.requestAuthorization { status in
                handler(status == .authorized)
            }
        }
    }
}
