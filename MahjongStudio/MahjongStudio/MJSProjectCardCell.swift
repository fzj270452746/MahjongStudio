//
//  MJSProjectCardCell.swift
//  MahjongStudio
//
//  A glassmorphic project card showing a live mini-preview of the layout,
//  the name, tile count, updated date and a favorite star. Used in the
//  home screen collection view.
//

import UIKit

final class MJSProjectCardCell: UICollectionViewCell {

    static let reuseID = "MJSProjectCardCell"

    private let card = MJSGlassCardView()
    private let preview = MJSCanvasPreviewView()
    private let nameLabel = UILabel()
    private let metaLabel = UILabel()
    private let favoriteButton = UIButton(type: .system)

    var onToggleFavorite: (() -> Void)?

    override init(frame: CGRect) {
        super.init(frame: frame)
        configure()
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    private func configure() {
        contentView.addSubview(card)
        card.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            card.topAnchor.constraint(equalTo: contentView.topAnchor),
            card.bottomAnchor.constraint(equalTo: contentView.bottomAnchor),
            card.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            card.trailingAnchor.constraint(equalTo: contentView.trailingAnchor),
        ])

        let inner = card.contentView

        preview.translatesAutoresizingMaskIntoConstraints = false
        preview.layer.cornerRadius = MJSTheme.cornerMedium
        preview.layer.cornerCurve = .continuous
        preview.clipsToBounds = true
        inner.addSubview(preview)

        nameLabel.font = MJSTheme.titleFont(17)
        nameLabel.textColor = MJSTheme.textPrimary
        nameLabel.translatesAutoresizingMaskIntoConstraints = false
        inner.addSubview(nameLabel)

        metaLabel.font = MJSTheme.bodyFont(12)
        metaLabel.textColor = MJSTheme.textTertiary
        metaLabel.translatesAutoresizingMaskIntoConstraints = false
        inner.addSubview(metaLabel)

        favoriteButton.tintColor = MJSTheme.gold
        favoriteButton.translatesAutoresizingMaskIntoConstraints = false
        favoriteButton.addTarget(self, action: #selector(favoriteTapped), for: .touchUpInside)
        inner.addSubview(favoriteButton)

        NSLayoutConstraint.activate([
            preview.topAnchor.constraint(equalTo: inner.topAnchor, constant: 12),
            preview.leadingAnchor.constraint(equalTo: inner.leadingAnchor, constant: 12),
            preview.trailingAnchor.constraint(equalTo: inner.trailingAnchor, constant: -12),
            preview.heightAnchor.constraint(equalTo: preview.widthAnchor, multiplier: 0.62),

            nameLabel.topAnchor.constraint(equalTo: preview.bottomAnchor, constant: 10),
            nameLabel.leadingAnchor.constraint(equalTo: inner.leadingAnchor, constant: 14),
            nameLabel.trailingAnchor.constraint(equalTo: favoriteButton.leadingAnchor, constant: -8),

            metaLabel.topAnchor.constraint(equalTo: nameLabel.bottomAnchor, constant: 3),
            metaLabel.leadingAnchor.constraint(equalTo: inner.leadingAnchor, constant: 14),
            metaLabel.trailingAnchor.constraint(equalTo: inner.trailingAnchor, constant: -14),
            metaLabel.bottomAnchor.constraint(lessThanOrEqualTo: inner.bottomAnchor, constant: -12),

            favoriteButton.topAnchor.constraint(equalTo: preview.bottomAnchor, constant: 8),
            favoriteButton.trailingAnchor.constraint(equalTo: inner.trailingAnchor, constant: -10),
            favoriteButton.widthAnchor.constraint(equalToConstant: 34),
            favoriteButton.heightAnchor.constraint(equalToConstant: 34),
        ])
    }

    private static let dateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateStyle = .medium
        f.timeStyle = .short
        return f
    }()

    func configure(with project: MJSProject) {
        nameLabel.text = project.name
        let count = project.tileCount
        metaLabel.text = "\(count) tile\(count == 1 ? "" : "s") · \(Self.dateFormatter.string(from: project.updatedAt))"
        let star = project.isFavorite ? "star.fill" : "star"
        favoriteButton.setImage(UIImage(systemName: star), for: .normal)
        preview.tiles = project.tiles
    }

    @objc private func favoriteTapped() { onToggleFavorite?() }

    override var isHighlighted: Bool {
        didSet {
            UIView.animate(withDuration: 0.15) {
                self.card.transform = self.isHighlighted ? CGAffineTransform(scaleX: 0.97, y: 0.97) : .identity
            }
        }
    }

    override func prepareForReuse() {
        super.prepareForReuse()
        preview.tiles = []
        onToggleFavorite = nil
    }
}

/// Lightweight non-interactive view that renders a fitted preview of a tile
/// layout (used in cards and export confirmation).
final class MJSCanvasPreviewView: UIView {

    var tiles: [MJSPlacedTile] = [] {
        didSet { setNeedsDisplay() }
    }

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = UIColor(white: 1, alpha: 0.03)
        contentMode = .redraw
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func draw(_ rect: CGRect) {
        guard let ctx = UIGraphicsGetCurrentContext(), !tiles.isEmpty else { return }
        guard let bounds = MJSExportService.shared.contentBounds(of: tiles, padding: 16) else { return }

        let scale = min(rect.width / bounds.width, rect.height / bounds.height)
        let drawnW = bounds.width * scale
        let drawnH = bounds.height * scale
        let offsetX = (rect.width - drawnW) / 2
        let offsetY = (rect.height - drawnH) / 2

        ctx.saveGState()
        ctx.translateBy(x: offsetX, y: offsetY)
        ctx.scaleBy(x: scale, y: scale)
        ctx.translateBy(x: -bounds.minX, y: -bounds.minY)

        let nodeSize = MJSTileRenderer.nodeSize
        for tile in tiles.sorted(by: { $0.z < $1.z }) {
            let r = CGRect(x: tile.center.x - nodeSize.width / 2,
                           y: tile.center.y - nodeSize.height / 2,
                           width: nodeSize.width, height: nodeSize.height)
            MJSTileRenderer.draw(tile.type, in: ctx, bounds: r, elevation: 0)
        }
        ctx.restoreGState()
    }
}
