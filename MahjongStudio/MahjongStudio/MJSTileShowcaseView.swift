//
//  MJSTileShowcaseView.swift
//  MahjongStudio
//
//  The home-screen hero: several rows of mahjong tiles drifting horizontally,
//  adjacent rows moving in opposite directions at different speeds. It exists
//  to make the very first thing the user sees a wall of richly-rendered,
//  real-looking tiles. Tiles come from MJSTileImageCache so dozens on screen
//  stay smooth. Tapping a tile bubbles up so the host can react.
//

import UIKit

protocol MJSTileShowcaseViewDelegate: AnyObject {
    func tileShowcase(_ view: MJSTileShowcaseView, didTap type: MJSTileType)
}

final class MJSTileShowcaseView: UIView {

    weak var delegate: MJSTileShowcaseViewDelegate?

    /// Per-row tile width in points.
    var tileWidth: CGFloat = 58 { didSet { rebuildIfNeeded() } }
    /// Vertical gap between rows.
    var rowSpacing: CGFloat = 12
    /// Horizontal gap between tiles inside a row.
    var tileSpacing: CGFloat = 10

    private var rows: [MJSMarqueeRow] = []
    private var built = false

    // Each row gets its own randomized-but-deterministic tile sequence,
    // direction and speed for a lively, non-repeating wall.
    private let rowConfigs: [(speed: CGFloat, rightward: Bool, seed: Int)] = [
        (34, false, 1),
        (26, true,  2),
        (40, false, 3),
        (30, true,  4),
    ]

    override init(frame: CGRect) {
        super.init(frame: frame)
        clipsToBounds = true
        backgroundColor = .clear
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func layoutSubviews() {
        super.layoutSubviews()
        rebuildIfNeeded()
        for row in rows { row.frame.size.width = bounds.width; row.relayout() }
    }

    private func rebuildIfNeeded() {
        guard !built, bounds.width > 0 else {
            if bounds.width > 0 { /* width known but already built */ }
            return
        }
        built = true
        rows.forEach { $0.removeFromSuperview() }
        rows.removeAll()

        let tileHeight = tileWidth * MJSTileImageCache.aspect
        let usableHeight = bounds.height
        // How many rows actually fit in the given height.
        let rowStride = tileHeight + rowSpacing
        let count = max(1, min(rowConfigs.count, Int(usableHeight / rowStride)))

        var y: CGFloat = 0
        for i in 0..<count {
            let cfg = rowConfigs[i]
            let row = MJSMarqueeRow(tileWidth: tileWidth,
                                    tileSpacing: tileSpacing,
                                    speed: cfg.speed,
                                    rightward: cfg.rightward,
                                    tiles: Self.sequence(seed: cfg.seed))
            row.frame = CGRect(x: 0, y: y, width: bounds.width, height: tileHeight)
            row.onTap = { [weak self] type in
                guard let self = self else { return }
                self.delegate?.tileShowcase(self, didTap: type)
            }
            addSubview(row)
            rows.append(row)
            y += rowStride
        }
        startAnimating()
    }

    /// A deterministic shuffle of the full set so each row looks distinct
    /// without needing Math.random (also keeps it stable across redraws).
    private static func sequence(seed: Int) -> [MJSTileType] {
        let all = MJSTileType.allCases
        var result: [MJSTileType] = []
        var idx = seed * 7
        for _ in 0..<all.count {
            idx = (idx * 31 + 17) % all.count
            result.append(all[idx])
        }
        return result
    }

    func startAnimating() { rows.forEach { $0.startAnimating() } }
    func stopAnimating() { rows.forEach { $0.stopAnimating() } }
}

// MARK: - One marquee row

/// A single horizontally-scrolling, seamlessly-looping strip of tiles.
private final class MJSMarqueeRow: UIView {

    var onTap: ((MJSTileType) -> Void)?

    private let tileWidth: CGFloat
    private let tileSpacing: CGFloat
    private let speed: CGFloat
    private let rightward: Bool
    private let tiles: [MJSTileType]

    private let content = UIView()
    private var displayLink: CADisplayLink?
    private var lastTimestamp: CFTimeInterval = 0
    private var offset: CGFloat = 0
    private var unitWidth: CGFloat = 0   // width of one full tile sequence

    init(tileWidth: CGFloat, tileSpacing: CGFloat, speed: CGFloat,
         rightward: Bool, tiles: [MJSTileType]) {
        self.tileWidth = tileWidth
        self.tileSpacing = tileSpacing
        self.speed = speed
        self.rightward = rightward
        self.tiles = tiles
        super.init(frame: .zero)
        clipsToBounds = false
        addSubview(content)
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func relayout() {
        content.subviews.forEach { $0.removeFromSuperview() }
        let h = bounds.height
        let stride = tileWidth + tileSpacing
        unitWidth = stride * CGFloat(tiles.count)

        // Lay out enough copies to cover the view width plus one full unit,
        // so we can wrap seamlessly.
        let needed = Int(ceil((bounds.width + unitWidth) / unitWidth)) + 1
        var x: CGFloat = 0
        for copy in 0..<needed {
            for (i, type) in tiles.enumerated() {
                let iv = makeTile(type)
                iv.frame = CGRect(x: x, y: 0, width: tileWidth, height: h)
                iv.tag = i
                content.addSubview(iv)
                x += stride
            }
            _ = copy
        }
        content.frame = CGRect(x: 0, y: 0, width: x, height: h)
    }

    private func makeTile(_ type: MJSTileType) -> UIImageView {
        let iv = UIImageView(image: MJSTileImageCache.shared.image(for: type, width: tileWidth))
        iv.contentMode = .scaleAspectFit
        iv.isUserInteractionEnabled = true
        // Soft drop shadow so tiles read as physical objects on the backdrop.
        iv.layer.shadowColor = UIColor.black.cgColor
        iv.layer.shadowOpacity = 0.35
        iv.layer.shadowRadius = 6
        iv.layer.shadowOffset = CGSize(width: 0, height: 4)
        let tap = UITapGestureRecognizer(target: self, action: #selector(handleTap(_:)))
        iv.addGestureRecognizer(tap)
        objc_setAssociatedObject(iv, &MJSMarqueeRow.typeKey, type.rawValue, .OBJC_ASSOCIATION_RETAIN)
        return iv
    }

    private static var typeKey: UInt8 = 0

    @objc private func handleTap(_ g: UITapGestureRecognizer) {
        guard let iv = g.view as? UIImageView,
              let raw = objc_getAssociatedObject(iv, &MJSMarqueeRow.typeKey) as? String,
              let type = MJSTileType(rawValue: raw) else { return }
        UIView.animate(withDuration: 0.09, animations: {
            iv.transform = CGAffineTransform(scaleX: 0.85, y: 0.85)
        }) { _ in
            UIView.animate(withDuration: 0.12) { iv.transform = .identity }
        }
        onTap?(type)
    }

    func startAnimating() {
        guard displayLink == nil else { return }
        let link = CADisplayLink(target: self, selector: #selector(step(_:)))
        link.add(to: .main, forMode: .common)
        displayLink = link
        lastTimestamp = 0
    }

    func stopAnimating() {
        displayLink?.invalidate()
        displayLink = nil
    }

    @objc private func step(_ link: CADisplayLink) {
        if lastTimestamp == 0 { lastTimestamp = link.timestamp; return }
        let dt = CGFloat(link.timestamp - lastTimestamp)
        lastTimestamp = link.timestamp
        guard unitWidth > 0 else { return }

        offset += speed * dt * (rightward ? 1 : -1)
        // Wrap within one unit width to keep the strip infinite.
        offset = offset.truncatingRemainder(dividingBy: unitWidth)
        let x = rightward ? offset - unitWidth : offset
        content.frame.origin.x = x
    }

    deinit { stopAnimating() }
}
