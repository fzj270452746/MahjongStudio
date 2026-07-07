//
//  MJSTileLibraryView.swift
//  MahjongStudio
//
//  Bottom drawer that lists every tile in the standard 34-tile set, grouped
//  by suit. Each cell renders the actual vector tile so the library matches
//  what lands on the canvas. Tapping a tile adds it to the canvas center.
//

import UIKit

protocol MJSTileLibraryViewDelegate: AnyObject {
    func tileLibrary(_ library: MJSTileLibraryView, didPick type: MJSTileType)
}

final class MJSTileLibraryView: UIView {

    weak var delegate: MJSTileLibraryViewDelegate?

    private let card = MJSGlassCardView()
    private let titleLabel = UILabel()
    private let grabber = UIView()
    private var collectionView: UICollectionView!

    private let sections = MJSTileType.librarySections

    override init(frame: CGRect) {
        super.init(frame: frame)
        configure()
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    private func configure() {
        card.cornerRadius = 26
        card.translatesAutoresizingMaskIntoConstraints = false
        addSubview(card)
        NSLayoutConstraint.activate([
            card.topAnchor.constraint(equalTo: topAnchor),
            card.bottomAnchor.constraint(equalTo: bottomAnchor, constant: 40),
            card.leadingAnchor.constraint(equalTo: leadingAnchor),
            card.trailingAnchor.constraint(equalTo: trailingAnchor),
        ])
        let inner = card.contentView

        grabber.backgroundColor = UIColor.white.withAlphaComponent(0.25)
        grabber.layer.cornerRadius = 2.5
        grabber.translatesAutoresizingMaskIntoConstraints = false
        inner.addSubview(grabber)

        titleLabel.text = "Tile Library"
        titleLabel.font = MJSTheme.titleFont(18)
        titleLabel.textColor = MJSTheme.textPrimary
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        inner.addSubview(titleLabel)

        let layout = UICollectionViewFlowLayout()
        layout.scrollDirection = .vertical
        layout.minimumInteritemSpacing = 12
        layout.minimumLineSpacing = 16
        layout.sectionInset = UIEdgeInsets(top: 8, left: 16, bottom: 24, right: 16)
        layout.headerReferenceSize = CGSize(width: 0, height: 30)

        collectionView = UICollectionView(frame: .zero, collectionViewLayout: layout)
        collectionView.backgroundColor = .clear
        collectionView.translatesAutoresizingMaskIntoConstraints = false
        collectionView.delegate = self
        collectionView.dataSource = self
        collectionView.register(MJSTileLibraryCell.self, forCellWithReuseIdentifier: MJSTileLibraryCell.reuseID)
        collectionView.register(MJSLibraryHeader.self,
                                forSupplementaryViewOfKind: UICollectionView.elementKindSectionHeader,
                                withReuseIdentifier: MJSLibraryHeader.reuseID)
        inner.addSubview(collectionView)

        NSLayoutConstraint.activate([
            grabber.topAnchor.constraint(equalTo: inner.topAnchor, constant: 10),
            grabber.centerXAnchor.constraint(equalTo: inner.centerXAnchor),
            grabber.widthAnchor.constraint(equalToConstant: 40),
            grabber.heightAnchor.constraint(equalToConstant: 5),

            titleLabel.topAnchor.constraint(equalTo: grabber.bottomAnchor, constant: 10),
            titleLabel.leadingAnchor.constraint(equalTo: inner.leadingAnchor, constant: 18),

            collectionView.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 8),
            collectionView.leadingAnchor.constraint(equalTo: inner.leadingAnchor),
            collectionView.trailingAnchor.constraint(equalTo: inner.trailingAnchor),
            collectionView.bottomAnchor.constraint(equalTo: inner.bottomAnchor),
        ])
    }
}

extension MJSTileLibraryView: UICollectionViewDataSource, UICollectionViewDelegate, UICollectionViewDelegateFlowLayout {

    func numberOfSections(in collectionView: UICollectionView) -> Int { sections.count }

    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        sections[section].tiles.count
    }

    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        let cell = collectionView.dequeueReusableCell(withReuseIdentifier: MJSTileLibraryCell.reuseID, for: indexPath) as! MJSTileLibraryCell
        cell.configure(with: sections[indexPath.section].tiles[indexPath.item])
        return cell
    }

    func collectionView(_ collectionView: UICollectionView,
                        viewForSupplementaryElementOfKind kind: String,
                        at indexPath: IndexPath) -> UICollectionReusableView {
        let header = collectionView.dequeueReusableSupplementaryView(ofKind: kind,
                                                                     withReuseIdentifier: MJSLibraryHeader.reuseID,
                                                                     for: indexPath) as! MJSLibraryHeader
        header.title = sections[indexPath.section].title
        return header
    }

    func collectionView(_ collectionView: UICollectionView, layout collectionViewLayout: UICollectionViewLayout, sizeForItemAt indexPath: IndexPath) -> CGSize {
        let columns: CGFloat = 5
        let spacing: CGFloat = 12
        let inset: CGFloat = 16
        let available = collectionView.bounds.width - inset * 2 - spacing * (columns - 1)
        let w = floor(available / columns)
        return CGSize(width: w, height: w * 1.34)
    }

    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        let type = sections[indexPath.section].tiles[indexPath.item]
        delegate?.tileLibrary(self, didPick: type)
        if let cell = collectionView.cellForItem(at: indexPath) {
            UIView.animate(withDuration: 0.1, animations: {
                cell.transform = CGAffineTransform(scaleX: 0.88, y: 0.88)
            }) { _ in
                UIView.animate(withDuration: 0.12) { cell.transform = .identity }
            }
        }
    }
}

// MARK: - Cells

final class MJSTileLibraryCell: UICollectionViewCell {
    static let reuseID = "MJSTileLibraryCell"

    private let tileView = MJSSingleTileView()
    private let label = UILabel()

    override init(frame: CGRect) {
        super.init(frame: frame)
        tileView.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(tileView)

        label.font = MJSTheme.bodyFont(10)
        label.textColor = MJSTheme.textTertiary
        label.textAlignment = .center
        label.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(label)

        NSLayoutConstraint.activate([
            tileView.topAnchor.constraint(equalTo: contentView.topAnchor),
            tileView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            tileView.trailingAnchor.constraint(equalTo: contentView.trailingAnchor),
            tileView.heightAnchor.constraint(equalTo: tileView.widthAnchor, multiplier: MJSTileRenderer.nodeSize.height / MJSTileRenderer.nodeSize.width),

            label.topAnchor.constraint(equalTo: tileView.bottomAnchor, constant: 2),
            label.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            label.trailingAnchor.constraint(equalTo: contentView.trailingAnchor),
        ])
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func configure(with type: MJSTileType) {
        tileView.tileType = type
        label.text = type.shortLabel
    }
}

/// Renders one static tile via the renderer.
final class MJSSingleTileView: UIView {
    var tileType: MJSTileType = .c1 { didSet { setNeedsDisplay() } }
    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .clear
        contentMode = .redraw
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }
    override func draw(_ rect: CGRect) {
        guard let ctx = UIGraphicsGetCurrentContext() else { return }
        let aspect = MJSTileRenderer.nodeSize.height / MJSTileRenderer.nodeSize.width
        let w = rect.width
        let h = w * aspect
        let r = CGRect(x: 0, y: (rect.height - h) / 2, width: w, height: h)
        MJSTileRenderer.draw(tileType, in: ctx, bounds: r, elevation: 0)
    }
}

final class MJSLibraryHeader: UICollectionReusableView {
    static let reuseID = "MJSLibraryHeader"
    private let label = UILabel()
    var title: String? { didSet { label.text = title?.uppercased() } }

    override init(frame: CGRect) {
        super.init(frame: frame)
        label.font = MJSTheme.titleFont(12)
        label.textColor = MJSTheme.jade
        label.translatesAutoresizingMaskIntoConstraints = false
        addSubview(label)
        NSLayoutConstraint.activate([
            label.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 18),
            label.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -6),
        ])
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }
}
