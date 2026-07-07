

import UIKit

final class MJSWorkspaceViewController: UIViewController {

    private var project: MJSProject
    private let background = MJSGradientBackgroundView()
    private let canvas = MJSCanvasView()

    // Bottom toolbar
    private let toolbar = MJSGlassCardView()
    private var addButton: MJSPrimaryButton!
    private let selectionStack = UIStackView()

    // Tile library drawer
    private let dimmer = UIView()
    private let library = MJSTileLibraryView()
    private var libraryBottom: NSLayoutConstraint!
    private var libraryVisible = false

    // Toolbar buttons that depend on state
    private var undoItem: UIBarButtonItem!
    private var redoItem: UIBarButtonItem!

    private var autosaveTimer: Timer?
    private var hasUnsavedChanges = false

    init(project: MJSProject) {
        self.project = project
        super.init(nibName: nil, bundle: nil)
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = project.name
        setupBackground()
        setupCanvas()
        setupNavBar()
        setupToolbar()
        setupLibrary()
        loadProject()
        NotificationCenter.default.addObserver(self, selector: #selector(tileContextRequested(_:)),
                                               name: .mjsTileContextRequested, object: nil)
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        background.startAnimating()
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        if hasUnsavedChanges { persist() }
        autosaveTimer?.invalidate()
    }

    override var preferredStatusBarStyle: UIStatusBarStyle { .lightContent }

    // MARK: - Setup

    private func setupBackground() {
        background.frame = view.bounds
        background.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.addSubview(background)
    }

    private func setupCanvas() {
        canvas.translatesAutoresizingMaskIntoConstraints = false
        canvas.delegate = self
        view.addSubview(canvas)
        NSLayoutConstraint.activate([
            canvas.topAnchor.constraint(equalTo: view.topAnchor),
            canvas.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            canvas.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            canvas.bottomAnchor.constraint(equalTo: view.bottomAnchor),
        ])
    }

    private func setupNavBar() {
        undoItem = UIBarButtonItem(image: UIImage(systemName: "arrow.uturn.backward"),
                                   style: .plain, target: self, action: #selector(undoTapped))
        redoItem = UIBarButtonItem(image: UIImage(systemName: "arrow.uturn.forward"),
                                   style: .plain, target: self, action: #selector(redoTapped))
        let menu = UIBarButtonItem(image: UIImage(systemName: "ellipsis.circle"),
                                   menu: buildOverflowMenu())
        let exportItem = UIBarButtonItem(image: UIImage(systemName: "square.and.arrow.up"),
                                         style: .plain, target: self, action: #selector(exportTapped))
        navigationItem.rightBarButtonItems = [menu, exportItem, redoItem, undoItem]
        updateUndoRedo()
    }

    private func setupToolbar() {
        toolbar.cornerRadius = 24
        toolbar.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(toolbar)

        addButton = MJSPrimaryButton(title: "Add Tile", systemIcon: "plus.circle.fill", style: .jade)
        addButton.translatesAutoresizingMaskIntoConstraints = false
        addButton.addTarget(self, action: #selector(toggleLibrary), for: .touchUpInside)
        toolbar.contentView.addSubview(addButton)

        // Selection actions (hidden until something is selected).
        selectionStack.axis = .horizontal
        selectionStack.distribution = .fillEqually
        selectionStack.spacing = 10
        selectionStack.translatesAutoresizingMaskIntoConstraints = false
        toolbar.contentView.addSubview(selectionStack)

        let dup = makeToolButton("plus.square.on.square", action: #selector(duplicateSelected))
        let front = makeToolButton("square.3.layers.3d.top.filled", action: #selector(bringToFront))
        let back = makeToolButton("square.3.layers.3d.bottom.filled", action: #selector(sendToBack))
        let del = makeToolButton("trash", action: #selector(deleteSelected), tint: MJSTheme.cinnabar)
        [dup, front, back, del].forEach { selectionStack.addArrangedSubview($0) }
        selectionStack.alpha = 0

        NSLayoutConstraint.activate([
            toolbar.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 14),
            toolbar.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -14),
            toolbar.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -10),
            toolbar.heightAnchor.constraint(equalToConstant: 72),

            addButton.leadingAnchor.constraint(equalTo: toolbar.contentView.leadingAnchor, constant: 14),
            addButton.centerYAnchor.constraint(equalTo: toolbar.contentView.centerYAnchor),
            addButton.widthAnchor.constraint(equalToConstant: 150),

            selectionStack.leadingAnchor.constraint(equalTo: addButton.trailingAnchor, constant: 12),
            selectionStack.trailingAnchor.constraint(equalTo: toolbar.contentView.trailingAnchor, constant: -14),
            selectionStack.centerYAnchor.constraint(equalTo: toolbar.contentView.centerYAnchor),
            selectionStack.heightAnchor.constraint(equalToConstant: 46),
        ])
    }

    private func makeToolButton(_ icon: String, action: Selector, tint: UIColor = MJSTheme.textPrimary) -> UIButton {
        let b = UIButton(type: .system)
        b.setImage(UIImage(systemName: icon), for: .normal)
        b.tintColor = tint
        b.backgroundColor = UIColor.white.withAlphaComponent(0.08)
        b.layer.cornerRadius = 12
        b.layer.cornerCurve = .continuous
        b.addTarget(self, action: action, for: .touchUpInside)
        return b
    }

    private func setupLibrary() {
        dimmer.backgroundColor = UIColor.black.withAlphaComponent(0.45)
        dimmer.alpha = 0
        dimmer.translatesAutoresizingMaskIntoConstraints = false
        dimmer.addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(toggleLibrary)))
        view.addSubview(dimmer)

        library.delegate = self
        library.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(library)

        libraryBottom = library.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: 600)
        NSLayoutConstraint.activate([
            dimmer.topAnchor.constraint(equalTo: view.topAnchor),
            dimmer.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            dimmer.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            dimmer.trailingAnchor.constraint(equalTo: view.trailingAnchor),

            library.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            library.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            library.heightAnchor.constraint(equalToConstant: 460),
            libraryBottom,
        ])
        dimmer.isHidden = true
    }

    private func buildOverflowMenu() -> UIMenu {
        let export = UIAction(title: "Export Image", image: UIImage(systemName: "square.and.arrow.up")) { [weak self] _ in
            self?.exportTapped()
        }
        let save = UIAction(title: "Save", image: UIImage(systemName: "tray.and.arrow.down")) { [weak self] _ in
            self?.persist(); self?.toast("Saved")
        }
        let saveAs = UIAction(title: "Save As New", image: UIImage(systemName: "doc.on.doc")) { [weak self] _ in
            self?.saveAsNew()
        }
        let note = UIAction(title: "Edit Note", image: UIImage(systemName: "note.text")) { [weak self] _ in
            self?.editNote()
        }
        let grid = UIAction(title: "Toggle Grid", image: UIImage(systemName: "grid")) { [weak self] _ in
            self?.toggleGrid()
        }
        let snap = UIAction(title: "Toggle Snap", image: UIImage(systemName: "dot.squareshape.split.2x2")) { [weak self] _ in
            self?.toggleSnap()
        }
        let clear = UIAction(title: "Clear Canvas", image: UIImage(systemName: "xmark.bin"), attributes: .destructive) { [weak self] _ in
            self?.confirmClear()
        }
        return UIMenu(children: [save, saveAs, note, UIMenu(title: "", options: .displayInline, children: [grid, snap]), clear])
    }

    // MARK: - Load

    private func loadProject() {
        canvas.loadSession(tiles: project.tiles,
                           scale: project.canvasScale,
                           offset: project.canvasOffset,
                           gridOn: project.gridEnabled,
                           snapOn: project.snapEnabled)
    }

    // MARK: - Actions: tiles

    @objc private func toggleLibrary() {
        libraryVisible.toggle()
        if libraryVisible { dimmer.isHidden = false }
        libraryBottom.constant = libraryVisible ? 40 : 600
        UIView.animate(withDuration: 0.32, delay: 0,
                       usingSpringWithDamping: 0.85, initialSpringVelocity: 0.3,
                       options: [.curveEaseOut]) {
            self.dimmer.alpha = self.libraryVisible ? 1 : 0
            self.view.layoutIfNeeded()
        } completion: { _ in
            if !self.libraryVisible { self.dimmer.isHidden = true }
        }
    }

    @objc private func duplicateSelected() { canvas.manager.duplicateSelected(); markEdited() }
    @objc private func deleteSelected() { canvas.manager.deleteSelected(); markEdited() }
    @objc private func bringToFront() {
        canvas.manager.selection.forEach { canvas.manager.bringToFront(id: $0) }
        markEdited()
    }
    @objc private func sendToBack() {
        canvas.manager.selection.forEach { canvas.manager.sendToBack(id: $0) }
        markEdited()
    }

    @objc private func undoTapped() { canvas.manager.undo(); markEdited() }
    @objc private func redoTapped() { canvas.manager.redo(); markEdited() }

    // MARK: - Actions: settings toggles

    private func toggleGrid() {
        project.gridEnabled.toggle()
        canvas.showGrid = project.gridEnabled
        markEdited()
        toast(project.gridEnabled ? "Grid on" : "Grid off")
    }
    private func toggleSnap() {
        project.snapEnabled.toggle()
        canvas.snapEnabled = project.snapEnabled
        markEdited()
        toast(project.snapEnabled ? "Snap on" : "Snap off")
    }

    private func confirmClear() {
        let alert = UIAlertController(title: "Clear canvas?",
                                      message: "All tiles will be removed. You can undo this.",
                                      preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        alert.addAction(UIAlertAction(title: "Clear", style: .destructive) { [weak self] _ in
            self?.canvas.manager.clearAll()
            self?.markEdited()
        })
        present(alert, animated: true)
    }

    // MARK: - Save

    private func currentProjectSnapshot() -> MJSProject {
        var p = project
        p.tiles = canvas.manager.tiles
        p.canvasScale = canvas.currentZoom
        p.canvasOffset = canvas.currentOffset
        return p
    }

    private func persist() {
        let snapshot = currentProjectSnapshot()
        MJSProjectManager.shared.save(snapshot)
        project = snapshot
        hasUnsavedChanges = false
    }

    private func saveAsNew() {
        let alert = UIAlertController(title: "Save As New", message: nil, preferredStyle: .alert)
        alert.addTextField { $0.text = self.project.name + " Copy" }
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        alert.addAction(UIAlertAction(title: "Save", style: .default) { [weak self] _ in
            guard let self = self else { return }
            let name = alert.textFields?.first?.text?.trimmingCharacters(in: .whitespaces)
            let newProj = MJSProjectManager.shared.saveAsNew(self.currentProjectSnapshot(),
                                                             name: name?.isEmpty == false ? name! : self.project.name + " Copy")
            self.project = newProj
            self.title = newProj.name
            self.hasUnsavedChanges = false
            self.toast("Saved as \(newProj.name)")
        })
        present(alert, animated: true)
    }

    private func editNote() {
        let alert = UIAlertController(title: "Note", message: "Add a note for this layout.", preferredStyle: .alert)
        alert.addTextField { $0.text = self.project.note }
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        alert.addAction(UIAlertAction(title: "Save", style: .default) { [weak self] _ in
            guard let self = self else { return }
            self.project.note = alert.textFields?.first?.text
            MJSProjectManager.shared.setNote(self.project, note: self.project.note)
            self.toast("Note saved")
        })
        present(alert, animated: true)
    }

    // MARK: - Export

    @objc func exportTapped() {
        let snapshot = currentProjectSnapshot()
        guard !snapshot.tiles.isEmpty else {
            toast("Add some tiles first")
            return
        }
        let vc = MJSExportViewController(project: snapshot)
        let nav = MJSNavigationController(rootViewController: vc)
        nav.modalPresentationStyle = .fullScreen
        present(nav, animated: true)
    }

    // MARK: - Editing bookkeeping

    private func markEdited() {
        hasUnsavedChanges = true
        updateUndoRedo()
        scheduleAutosave()
    }

    private func updateUndoRedo() {
        undoItem.isEnabled = canvas.manager.canUndo
        redoItem.isEnabled = canvas.manager.canRedo
    }

    private func scheduleAutosave() {
        guard MJSSettingsService.shared.autosaveEnabled else { return }
        autosaveTimer?.invalidate()
        autosaveTimer = Timer.scheduledTimer(withTimeInterval: 1.2, repeats: false) { [weak self] _ in
            self?.persist()
        }
    }

    // MARK: - Per-tile context

    @objc private func tileContextRequested(_ note: Notification) {
        guard let id = note.userInfo?["id"] as? UUID else { return }
        let sheet = UIAlertController(title: "Tile", message: nil, preferredStyle: .actionSheet)
        sheet.addAction(UIAlertAction(title: "Duplicate", style: .default) { [weak self] _ in
            self?.canvas.manager.duplicate(id: id); self?.markEdited()
        })
        sheet.addAction(UIAlertAction(title: "Bring to Front", style: .default) { [weak self] _ in
            self?.canvas.manager.bringToFront(id: id); self?.markEdited()
        })
        sheet.addAction(UIAlertAction(title: "Send to Back", style: .default) { [weak self] _ in
            self?.canvas.manager.sendToBack(id: id); self?.markEdited()
        })
        sheet.addAction(UIAlertAction(title: "Delete", style: .destructive) { [weak self] _ in
            self?.canvas.manager.delete(id: id); self?.markEdited()
        })
        sheet.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        if let pop = sheet.popoverPresentationController {
            pop.sourceView = view
            pop.sourceRect = CGRect(x: view.bounds.midX, y: view.bounds.midY, width: 1, height: 1)
        }
        present(sheet, animated: true)
    }

    // MARK: - Toast

    private func toast(_ message: String) {
        let label = PaddingLabel()
        label.text = message
        label.font = MJSTheme.bodyFont(14)
        label.textColor = .white
        label.backgroundColor = UIColor.black.withAlphaComponent(0.78)
        label.layer.cornerRadius = 14
        label.clipsToBounds = true
        label.alpha = 0
        label.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(label)
        NSLayoutConstraint.activate([
            label.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            label.bottomAnchor.constraint(equalTo: toolbar.topAnchor, constant: -16),
        ])
        UIView.animate(withDuration: 0.2, animations: { label.alpha = 1 }) { _ in
            UIView.animate(withDuration: 0.3, delay: 1.1, options: []) { label.alpha = 0 } completion: { _ in
                label.removeFromSuperview()
            }
        }
    }
}

// MARK: - Canvas + library delegates

extension MJSWorkspaceViewController: MJSCanvasViewDelegate, MJSTileLibraryViewDelegate {

    func canvasViewSelectionChanged(_ canvas: MJSCanvasView) {
        let hasSelection = !canvas.manager.selection.isEmpty
        UIView.animate(withDuration: 0.2) {
            self.selectionStack.alpha = hasSelection ? 1 : 0
        }
        updateUndoRedo()
    }

    func canvasViewDidEdit(_ canvas: MJSCanvasView) {
        markEdited()
    }

    func tileLibrary(_ library: MJSTileLibraryView, didPick type: MJSTileType) {
        canvas.addTile(type)
        markEdited()
    }
}

/// Small label with inset padding for toasts.
final class PaddingLabel: UILabel {
    private let inset = UIEdgeInsets(top: 8, left: 16, bottom: 8, right: 16)
    override func drawText(in rect: CGRect) { super.drawText(in: rect.inset(by: inset)) }
    override var intrinsicContentSize: CGSize {
        let s = super.intrinsicContentSize
        return CGSize(width: s.width + inset.left + inset.right,
                      height: s.height + inset.top + inset.bottom)
    }
}
