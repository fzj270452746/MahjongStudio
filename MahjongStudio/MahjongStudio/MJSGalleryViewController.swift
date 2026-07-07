//
//  MJSGalleryViewController.swift
//  MahjongStudio
//
//  A full "tile vault" screen: every tile in the standard 34-piece set shown
//  large and richly rendered, grouped by suit. It's the showroom for the
//  renderer — purely to let users browse a lot of real-looking tiles. Each
//  card is a cached vector image; tapping opens the 3D detail close-up.
//

import UIKit

final class MJSGalleryViewController: UIViewController {

    private let background = MJSGradientBackgroundView()
    private var collectionView: UICollectionView!
    private let sections = MJSTileType.librarySections

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Tile Library · All 34"
        setupBackground()
        setupCollectionView()
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        background.startAnimating()
        animateCardsIn()
    }

    override var preferredStatusBarStyle: UIStatusBarStyle { .lightContent }

    // MARK: - Setup

    private func setupBackground() {
        background.frame = view.bounds
        background.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.addSubview(background)
    }

    private func setupCollectionView() {
        let layout = UICollectionViewFlowLayout()
        layout.scrollDirection = .vertical
        layout.minimumInteritemSpacing = 14
        layout.minimumLineSpacing = 18
        layout.sectionInset = UIEdgeInsets(top: 10, left: 18, bottom: 30, right: 18)
        layout.headerReferenceSize = CGSize(width: 0, height: 44)

        collectionView = UICollectionView(frame: view.bounds, collectionViewLayout: layout)
        collectionView.backgroundColor = .clear
        collectionView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        collectionView.alwaysBounceVertical = true
        collectionView.contentInsetAdjustmentBehavior = .always
        collectionView.delegate = self
        collectionView.dataSource = self
        collectionView.register(MJSGalleryCell.self, forCellWithReuseIdentifier: MJSGalleryCell.reuseID)
        collectionView.register(MJSGalleryHeader.self,
                                forSupplementaryViewOfKind: UICollectionView.elementKindSectionHeader,
                                withReuseIdentifier: MJSGalleryHeader.reuseID)
        view.addSubview(collectionView)
    }

    private func animateCardsIn() {
        for cell in collectionView.visibleCells {
            cell.alpha = 0
            cell.transform = CGAffineTransform(translationX: 0, y: 24)
        }
        for (i, cell) in collectionView.visibleCells.enumerated() {
            UIView.animate(withDuration: 0.4, delay: Double(i) * 0.02,
                           usingSpringWithDamping: 0.8, initialSpringVelocity: 0.4,
                           options: []) {
                cell.alpha = 1
                cell.transform = .identity
            }
        }
    }
}

// MARK: - Collection view

extension MJSGalleryViewController: UICollectionViewDataSource, UICollectionViewDelegate, UICollectionViewDelegateFlowLayout {

    func numberOfSections(in collectionView: UICollectionView) -> Int { sections.count }

    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        sections[section].tiles.count
    }

    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        let cell = collectionView.dequeueReusableCell(withReuseIdentifier: MJSGalleryCell.reuseID, for: indexPath) as! MJSGalleryCell
        cell.configure(with: sections[indexPath.section].tiles[indexPath.item])
        return cell
    }

    func collectionView(_ collectionView: UICollectionView,
                        viewForSupplementaryElementOfKind kind: String,
                        at indexPath: IndexPath) -> UICollectionReusableView {
        let header = collectionView.dequeueReusableSupplementaryView(
            ofKind: kind, withReuseIdentifier: MJSGalleryHeader.reuseID, for: indexPath) as! MJSGalleryHeader
        header.configure(title: sections[indexPath.section].title,
                         count: sections[indexPath.section].tiles.count)
        return header
    }

    func collectionView(_ collectionView: UICollectionView, layout collectionViewLayout: UICollectionViewLayout, sizeForItemAt indexPath: IndexPath) -> CGSize {
        let columns: CGFloat = 4
        let spacing: CGFloat = 14
        let inset: CGFloat = 18
        let available = collectionView.bounds.width - inset * 2 - spacing * (columns - 1)
        let w = floor(available / columns)
        // Card holds the tile (with thickness) plus a small label strip.
        return CGSize(width: w, height: w * MJSTileImageCache.aspect + 26)
    }

    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        let type = sections[indexPath.section].tiles[indexPath.item]
        if let cell = collectionView.cellForItem(at: indexPath) {
            UIView.animate(withDuration: 0.09, animations: {
                cell.transform = CGAffineTransform(scaleX: 0.9, y: 0.9)
            }) { _ in
                UIView.animate(withDuration: 0.12) { cell.transform = .identity }
            }
        }
        let detail = MJSTileDetailViewController(type: type)
        present(detail, animated: true)
    }
}

// MARK: - Cell

final class MJSGalleryCell: UICollectionViewCell {
    static let reuseID = "MJSGalleryCell"

    private let card = MJSGlassCardView()
    private let tileImageView = UIImageView()
    private let label = UILabel()

    override init(frame: CGRect) {
        super.init(frame: frame)

        card.cornerRadius = MJSTheme.cornerMedium
        card.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(card)

        tileImageView.contentMode = .scaleAspectFit
        tileImageView.translatesAutoresizingMaskIntoConstraints = false
        tileImageView.layer.shadowColor = UIColor.black.cgColor
        tileImageView.layer.shadowOpacity = 0.3
        tileImageView.layer.shadowRadius = 5
        tileImageView.layer.shadowOffset = CGSize(width: 0, height: 3)
        card.contentView.addSubview(tileImageView)

        label.font = MJSTheme.bodyFont(11)
        label.textColor = MJSTheme.textSecondary
        label.textAlignment = .center
        label.translatesAutoresizingMaskIntoConstraints = false
        card.contentView.addSubview(label)

        NSLayoutConstraint.activate([
            card.topAnchor.constraint(equalTo: contentView.topAnchor),
            card.bottomAnchor.constraint(equalTo: contentView.bottomAnchor),
            card.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            card.trailingAnchor.constraint(equalTo: contentView.trailingAnchor),

            tileImageView.topAnchor.constraint(equalTo: card.contentView.topAnchor, constant: 8),
            tileImageView.centerXAnchor.constraint(equalTo: card.contentView.centerXAnchor),
            tileImageView.widthAnchor.constraint(equalTo: card.contentView.widthAnchor, multiplier: 0.66),
            tileImageView.heightAnchor.constraint(equalTo: tileImageView.widthAnchor, multiplier: MJSTileImageCache.aspect),

            label.topAnchor.constraint(equalTo: tileImageView.bottomAnchor, constant: 4),
            label.leadingAnchor.constraint(equalTo: card.contentView.leadingAnchor, constant: 2),
            label.trailingAnchor.constraint(equalTo: card.contentView.trailingAnchor, constant: -2),
        ])
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func configure(with type: MJSTileType) {
        // Render at ~2x the on-screen width for crispness; cache buckets it.
        let targetWidth = bounds.width * 0.66 * UIScreen.main.scale
        tileImageView.image = MJSTileImageCache.shared.image(for: type, width: max(60, targetWidth))
        label.text = type.shortLabel
    }

    override func prepareForReuse() {
        super.prepareForReuse()
        transform = .identity
        alpha = 1
    }
}

// MARK: - Section header

final class MJSGalleryHeader: UICollectionReusableView {
    static let reuseID = "MJSGalleryHeader"

    private let titleLabel = UILabel()
    private let countLabel = UILabel()
    private let accent = UIView()

    override init(frame: CGRect) {
        super.init(frame: frame)

        accent.backgroundColor = MJSTheme.jade
        accent.layer.cornerRadius = 2
        accent.translatesAutoresizingMaskIntoConstraints = false
        addSubview(accent)

        titleLabel.font = MJSTheme.titleFont(17)
        titleLabel.textColor = MJSTheme.textPrimary
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        addSubview(titleLabel)

        countLabel.font = MJSTheme.bodyFont(12)
        countLabel.textColor = MJSTheme.textTertiary
        countLabel.translatesAutoresizingMaskIntoConstraints = false
        addSubview(countLabel)

        NSLayoutConstraint.activate([
            accent.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 18),
            accent.centerYAnchor.constraint(equalTo: titleLabel.centerYAnchor),
            accent.widthAnchor.constraint(equalToConstant: 4),
            accent.heightAnchor.constraint(equalToConstant: 18),

            titleLabel.leadingAnchor.constraint(equalTo: accent.trailingAnchor, constant: 10),
            titleLabel.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -8),

            countLabel.leadingAnchor.constraint(equalTo: titleLabel.trailingAnchor, constant: 8),
            countLabel.lastBaselineAnchor.constraint(equalTo: titleLabel.lastBaselineAnchor),
        ])
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func configure(title: String, count: Int) {
        titleLabel.text = title
        countLabel.text = "\(count) tiles"
    }
}
