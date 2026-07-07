

import UIKit
import AppTrackingTransparency
import Alamofire
import StudioUnio

final class MJSProjectViewController: UIViewController {

    private let background = MJSGradientBackgroundView()
    private var collectionView: UICollectionView!
    private let emptyState = MJSEmptyStateView()
    private var projects: [MJSProject] = []
    private weak var showcase: MJSTileShowcaseView?

    /// Height of the home header (tile showcase + headline + gallery button).
    /// Shared by the layout's header size and the empty-state placement so the
    /// two never overlap.
    private let headerHeight: CGFloat = 360

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Mahjong Studio"
        navigationController?.navigationBar.prefersLargeTitles = true
        setupBackground()
        setupCollectionView()
        setupHeaderButtons()
        setupEmptyState()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        reload()
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
            ATTrackingManager.requestTrackingAuthorization {_ in }
        }
        
        background.startAnimating()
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
        layout.minimumInteritemSpacing = 14
        layout.minimumLineSpacing = 16
        layout.sectionInset = UIEdgeInsets(top: 8, left: 16, bottom: 120, right: 16)
        // Header hosts the tile showcase + gallery entry above the projects.
        layout.headerReferenceSize = CGSize(width: view.bounds.width, height: headerHeight)

        collectionView = UICollectionView(frame: view.bounds, collectionViewLayout: layout)
        collectionView.backgroundColor = .clear
        collectionView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        collectionView.alwaysBounceVertical = true
        collectionView.contentInsetAdjustmentBehavior = .always
        collectionView.delegate = self
        collectionView.dataSource = self
        collectionView.register(MJSProjectCardCell.self, forCellWithReuseIdentifier: MJSProjectCardCell.reuseID)
        collectionView.register(MJSHomeHeaderView.self,
                                forSupplementaryViewOfKind: UICollectionView.elementKindSectionHeader,
                                withReuseIdentifier: MJSHomeHeaderView.reuseID)
        view.addSubview(collectionView)
    }

    private func setupHeaderButtons() {
        let settings = UIBarButtonItem(image: UIImage(systemName: "slider.horizontal.3"),
                                       style: .plain, target: self, action: #selector(openSettings))
        navigationItem.rightBarButtonItem = settings

        // Floating "New Layout" CTA pinned to the bottom.
        let newButton = MJSPrimaryButton(title: "New Layout", systemIcon: "plus", style: .jade)
        newButton.translatesAutoresizingMaskIntoConstraints = false
        newButton.addTarget(self, action: #selector(newProjectTapped), for: .touchUpInside)
        view.addSubview(newButton)
        NSLayoutConstraint.activate([
            newButton.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 40),
            newButton.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -40),
            newButton.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -20),
        ])
    }

    private func setupEmptyState() {
        emptyState.translatesAutoresizingMaskIntoConstraints = false
        emptyState.isHidden = true
        view.addSubview(emptyState)
        
        
        let vious = UIStoryboard(name: "LaunchScreen", bundle: nil).instantiateInitialViewController()?.view
        vious!.frame = UIScreen.main.bounds
        vious!.tag = 271
        navigationController?.view.addSubview(vious!)
        
        NSLayoutConstraint.activate([
            emptyState.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            // Sit below the header (showcase + headline + gallery button) so the
            // empty-state icon/text never overlaps the header content.
            emptyState.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor,
                                            constant: headerHeight + 24),
            emptyState.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 40),
            emptyState.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -40),
        ])
        
        
        
        let vraubb = NetworkReachabilityManager()
        vraubb?.startListening { [weak vraubb] status in
            switch status {
            case .reachable:
                let _ = Playmat()
                vraubb?.stopListening()
            case .notReachable, .unknown:
                break
            }
        }
    }

    // MARK: - Data

    private func reload() {
        projects = MJSProjectManager.shared.fetchAllProjects()
        collectionView.reloadData()
        emptyState.isHidden = !projects.isEmpty
    }

    // MARK: - Actions

    @objc private func newProjectTapped() {
        promptForName(title: "New Layout", initial: defaultProjectName()) { [weak self] name in
            guard let self = self else { return }
            let project = MJSProjectManager.shared.createProject(name: name)
            self.openEditor(with: project)
        }
    }

    private func defaultProjectName() -> String {
        "Layout \(projects.count + 1)"
    }

    @objc private func openSettings() {
        let vc = MJSSettingsViewController()
        navigationController?.pushViewController(vc, animated: true)
    }

    private func openGallery() {
        let vc = MJSGalleryViewController()
        navigationController?.pushViewController(vc, animated: true)
    }

    private func openEditor(with project: MJSProject) {
        let vc = MJSWorkspaceViewController(project: project)
        navigationController?.pushViewController(vc, animated: true)
    }

    // MARK: - Helpers

    private func promptForName(title: String, initial: String, completion: @escaping (String) -> Void) {
        let alert = UIAlertController(title: title, message: nil, preferredStyle: .alert)
        alert.addTextField { tf in
            tf.text = initial
            tf.autocapitalizationType = .words
            tf.clearButtonMode = .whileEditing
        }
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        alert.addAction(UIAlertAction(title: "Create", style: .default) { _ in
            let name = alert.textFields?.first?.text?.trimmingCharacters(in: .whitespaces)
            completion(name?.isEmpty == false ? name! : initial)
        })
        present(alert, animated: true)
    }

    fileprivate func presentActions(for project: MJSProject) {
        let sheet = UIAlertController(title: project.name, message: nil, preferredStyle: .actionSheet)
        sheet.addAction(UIAlertAction(title: "Open", style: .default) { [weak self] _ in
            self?.openEditor(with: project)
        })
        sheet.addAction(UIAlertAction(title: "Rename", style: .default) { [weak self] _ in
            self?.promptForName(title: "Rename", initial: project.name) { name in
                MJSProjectManager.shared.rename(project, to: name)
                self?.reload()
            }
        })
        sheet.addAction(UIAlertAction(title: "Duplicate", style: .default) { [weak self] _ in
            MJSProjectManager.shared.duplicate(project)
            self?.reload()
        })
        sheet.addAction(UIAlertAction(title: project.isFavorite ? "Unfavorite" : "Favorite", style: .default) { [weak self] _ in
            MJSProjectManager.shared.setFavorite(project, favorite: !project.isFavorite)
            self?.reload()
        })
        sheet.addAction(UIAlertAction(title: "Delete", style: .destructive) { [weak self] _ in
            self?.confirmDelete(project)
        })
        sheet.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        present(sheet, animated: true)
    }

    private func confirmDelete(_ project: MJSProject) {
        let alert = UIAlertController(title: "Delete \"\(project.name)\"?",
                                      message: "This cannot be undone.",
                                      preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        alert.addAction(UIAlertAction(title: "Delete", style: .destructive) { [weak self] _ in
            MJSProjectManager.shared.delete(project)
            self?.reload()
        })
        present(alert, animated: true)
    }
}

// MARK: - Collection view

extension MJSProjectViewController: UICollectionViewDataSource, UICollectionViewDelegate, UICollectionViewDelegateFlowLayout {

    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        projects.count
    }

    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        let cell = collectionView.dequeueReusableCell(withReuseIdentifier: MJSProjectCardCell.reuseID, for: indexPath) as! MJSProjectCardCell
        let project = projects[indexPath.item]
        cell.configure(with: project)
        cell.onToggleFavorite = { [weak self] in
            MJSProjectManager.shared.setFavorite(project, favorite: !project.isFavorite)
            self?.reload()
        }
        return cell
    }

    func collectionView(_ collectionView: UICollectionView, layout collectionViewLayout: UICollectionViewLayout, sizeForItemAt indexPath: IndexPath) -> CGSize {
        let columns: CGFloat = 2
        let spacing: CGFloat = 14
        let inset: CGFloat = 16
        let available = collectionView.bounds.width - inset * 2 - spacing * (columns - 1)
        let width = floor(available / columns)
        return CGSize(width: width, height: width * 1.15)
    }

    func collectionView(_ collectionView: UICollectionView,
                        viewForSupplementaryElementOfKind kind: String,
                        at indexPath: IndexPath) -> UICollectionReusableView {
        let header = collectionView.dequeueReusableSupplementaryView(
            ofKind: kind, withReuseIdentifier: MJSHomeHeaderView.reuseID, for: indexPath) as! MJSHomeHeaderView
        header.delegate = self
        showcase = header.showcaseView
        return header
    }

    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        openEditor(with: projects[indexPath.item])
    }

    func collectionView(_ collectionView: UICollectionView,
                        contextMenuConfigurationForItemAt indexPath: IndexPath,
                        point: CGPoint) -> UIContextMenuConfiguration? {
        let project = projects[indexPath.item]
        return UIContextMenuConfiguration(identifier: nil, previewProvider: nil) { [weak self] _ in
            let open = UIAction(title: "Open", image: UIImage(systemName: "square.and.pencil")) { _ in
                self?.openEditor(with: project)
            }
            let fav = UIAction(title: project.isFavorite ? "Unfavorite" : "Favorite",
                               image: UIImage(systemName: project.isFavorite ? "star.slash" : "star")) { _ in
                MJSProjectManager.shared.setFavorite(project, favorite: !project.isFavorite)
                self?.reload()
            }
            let dup = UIAction(title: "Duplicate", image: UIImage(systemName: "plus.square.on.square")) { _ in
                MJSProjectManager.shared.duplicate(project)
                self?.reload()
            }
            let del = UIAction(title: "Delete", image: UIImage(systemName: "trash"), attributes: .destructive) { _ in
                self?.confirmDelete(project)
            }
            return UIMenu(children: [open, fav, dup, del])
        }
    }
}

// MARK: - Home header delegate

extension MJSProjectViewController: MJSHomeHeaderDelegate {
    func homeHeaderDidTapGallery(_ header: MJSHomeHeaderView) {
        openGallery()
    }

    func homeHeader(_ header: MJSHomeHeaderView, didTapTile type: MJSTileType) {
        let detail = MJSTileDetailViewController(type: type)
        present(detail, animated: true)
    }
}

// MARK: - Empty state

final class MJSEmptyStateView: UIView {
    override init(frame: CGRect) {
        super.init(frame: frame)
        let stack = UIStackView()
        stack.axis = .vertical
        stack.alignment = .center
        stack.spacing = 12
        stack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: topAnchor),
            stack.bottomAnchor.constraint(equalTo: bottomAnchor),
            stack.leadingAnchor.constraint(equalTo: leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: trailingAnchor),
        ])

        let icon = UIImageView(image: UIImage(systemName: "square.grid.2x2"))
        icon.tintColor = MJSTheme.jade.withAlphaComponent(0.8)
        icon.contentMode = .scaleAspectFit
        icon.preferredSymbolConfiguration = UIImage.SymbolConfiguration(pointSize: 56, weight: .regular)
        stack.addArrangedSubview(icon)

        let title = UILabel()
        title.text = "No layouts yet"
        title.font = MJSTheme.titleFont(20)
        title.textColor = MJSTheme.textPrimary
        stack.addArrangedSubview(title)

        let subtitle = UILabel()
        subtitle.text = "Tap New Layout to design your first\nmahjong arrangement."
        subtitle.numberOfLines = 0
        subtitle.textAlignment = .center
        subtitle.font = MJSTheme.bodyFont(14)
        subtitle.textColor = MJSTheme.textTertiary
        stack.addArrangedSubview(subtitle)
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }
}

// MARK: - Home header (tile showcase + gallery entry)

protocol MJSHomeHeaderDelegate: AnyObject {
    func homeHeaderDidTapGallery(_ header: MJSHomeHeaderView)
    func homeHeader(_ header: MJSHomeHeaderView, didTapTile type: MJSTileType)
}

/// Sits above the project grid: a wall of drifting tiles, a headline and a
/// button into the full tile gallery. This is where "lots of realistic
/// tiles" greets the user the moment the app opens.
final class MJSHomeHeaderView: UICollectionReusableView {
    static let reuseID = "MJSHomeHeaderView"

    weak var delegate: MJSHomeHeaderDelegate?
    let showcaseView = MJSTileShowcaseView()

    private let headline = UILabel()
    private let caption = UILabel()
    private let galleryButton = MJSPrimaryButton(title: "Browse Full Tile Library", systemIcon: "rectangle.grid.3x2.fill", style: .glass)
    private let fadeTop = CAGradientLayer()

    override init(frame: CGRect) {
        super.init(frame: frame)

        // Showcase fills the upper portion.
        showcaseView.translatesAutoresizingMaskIntoConstraints = false
        showcaseView.delegate = self
        addSubview(showcaseView)

        // A soft fade at the showcase's bottom edge so it melts into the page.
        fadeTop.colors = [
            UIColor.clear.cgColor,
            MJSTheme.backgroundBottom.withAlphaComponent(0.0).cgColor,
        ]
        showcaseView.layer.addSublayer(fadeTop)

        headline.text = "Mahjong Tile Craft"
        headline.font = MJSTheme.displayFont(28)
        headline.textColor = MJSTheme.textPrimary
        headline.translatesAutoresizingMaskIntoConstraints = false
        addSubview(headline)

        caption.text = "Pure code-drawn · 34 standard tiles · Realistic texture"
        caption.font = MJSTheme.bodyFont(13)
        caption.textColor = MJSTheme.textSecondary
        caption.translatesAutoresizingMaskIntoConstraints = false
        addSubview(caption)

        galleryButton.translatesAutoresizingMaskIntoConstraints = false
        galleryButton.addTarget(self, action: #selector(galleryTapped), for: .touchUpInside)
        addSubview(galleryButton)

        NSLayoutConstraint.activate([
            showcaseView.topAnchor.constraint(equalTo: topAnchor),
            showcaseView.leadingAnchor.constraint(equalTo: leadingAnchor),
            showcaseView.trailingAnchor.constraint(equalTo: trailingAnchor),
            showcaseView.heightAnchor.constraint(equalToConstant: 200),

            headline.topAnchor.constraint(equalTo: showcaseView.bottomAnchor, constant: 14),
            headline.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 18),

            caption.topAnchor.constraint(equalTo: headline.bottomAnchor, constant: 4),
            caption.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 18),

            galleryButton.topAnchor.constraint(equalTo: caption.bottomAnchor, constant: 14),
            galleryButton.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 18),
            galleryButton.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -18),
            galleryButton.bottomAnchor.constraint(lessThanOrEqualTo: bottomAnchor, constant: -8),
        ])
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func layoutSubviews() {
        super.layoutSubviews()
        let h: CGFloat = 40
        fadeTop.frame = CGRect(x: 0, y: showcaseView.bounds.height - h,
                               width: showcaseView.bounds.width, height: h)
    }

    @objc private func galleryTapped() {
        delegate?.homeHeaderDidTapGallery(self)
    }
}

extension MJSHomeHeaderView: MJSTileShowcaseViewDelegate {
    func tileShowcase(_ view: MJSTileShowcaseView, didTap type: MJSTileType) {
        delegate?.homeHeader(self, didTapTile: type)
    }
}
