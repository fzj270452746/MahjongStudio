//
//  MJSCanvasView.swift
//  MahjongStudio
//
//  The editable canvas. A UIScrollView provides two-finger zoom and pan and
//  double-tap-to-reset; its zoomed content view hosts the grid layer and the
//  tile node views. Single-finger gestures on the content drive tile
//  selection, dragging and marquee multi-select.
//
//  The view is a thin presentation layer over MJSCanvasManager: it observes
//  model changes and reconciles node views, and forwards user gestures back
//  into the manager.
//

import UIKit

protocol MJSCanvasViewDelegate: AnyObject {
    func canvasViewSelectionChanged(_ canvas: MJSCanvasView)
    func canvasViewDidEdit(_ canvas: MJSCanvasView)
}

final class MJSCanvasView: UIView {

    weak var delegate: MJSCanvasViewDelegate?
    let manager = MJSCanvasManager()

    private let scrollView = UIScrollView()
    private let contentView = UIView()
    private let grid = MJSCanvasGridView()

    /// Large fixed canvas working area in content coordinates.
    private let canvasSize = CGSize(width: 2400, height: 2400)
    private var nodes: [UUID: MJSTileNodeView] = [:]

    // Drag state.
    private var draggingNode: MJSTileNodeView?
    private var didMoveDuringDrag = false

    // Marquee state.
    private let marqueeLayer = CAShapeLayer()
    private var marqueeStart: CGPoint?

    private let haptics = UISelectionFeedbackGenerator()

    var showGrid: Bool {
        get { grid.showGrid }
        set { grid.showGrid = newValue }
    }
    var snapEnabled: Bool {
        get { manager.snapEnabled }
        set { manager.snapEnabled = newValue }
    }
    var guidesEnabled: Bool = true

    override init(frame: CGRect) {
        super.init(frame: frame)
        configure()
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    // MARK: - Setup

    private func configure() {
        manager.delegate = self

        scrollView.frame = bounds
        scrollView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        scrollView.minimumZoomScale = 0.4
        scrollView.maximumZoomScale = 3.0
        scrollView.delegate = self
        scrollView.showsVerticalScrollIndicator = false
        scrollView.showsHorizontalScrollIndicator = false
        scrollView.contentInsetAdjustmentBehavior = .never
        scrollView.bouncesZoom = true
        addSubview(scrollView)

        contentView.frame = CGRect(origin: .zero, size: canvasSize)
        scrollView.contentSize = canvasSize
        scrollView.addSubview(contentView)

        grid.frame = contentView.bounds
        grid.gridSpacing = manager.gridSpacing
        contentView.addSubview(grid)

        marqueeLayer.fillColor = MJSTheme.jade.withAlphaComponent(0.12).cgColor
        marqueeLayer.strokeColor = MJSTheme.jade.cgColor
        marqueeLayer.lineWidth = 1
        marqueeLayer.lineDashPattern = [4, 3]
        contentView.layer.addSublayer(marqueeLayer)

        setupGestures()
    }

    private func setupGestures() {
        // Double-tap to reset zoom.
        let doubleTap = UITapGestureRecognizer(target: self, action: #selector(handleDoubleTap(_:)))
        doubleTap.numberOfTapsRequired = 2
        scrollView.addGestureRecognizer(doubleTap)

        // Single tap to select / deselect.
        let tap = UITapGestureRecognizer(target: self, action: #selector(handleTap(_:)))
        tap.require(toFail: doubleTap)
        contentView.addGestureRecognizer(tap)

        // Pan: drags a tile, or draws a marquee on empty space.
        let pan = UIPanGestureRecognizer(target: self, action: #selector(handlePan(_:)))
        pan.maximumNumberOfTouches = 1
        pan.delegate = self
        contentView.addGestureRecognizer(pan)

        // Long press to bring up per-tile actions.
        let longPress = UILongPressGestureRecognizer(target: self, action: #selector(handleLongPress(_:)))
        contentView.addGestureRecognizer(longPress)
    }

    // MARK: - Session

    func loadSession(tiles: [MJSPlacedTile], scale: CGFloat, offset: CGPoint, gridOn: Bool, snapOn: Bool) {
        grid.showGrid = gridOn
        manager.snapEnabled = snapOn
        manager.load(tiles: tiles)
        layoutIfNeeded()
        // Restore zoom + center the view on the content origin by default.
        scrollView.zoomScale = max(scrollView.minimumZoomScale, min(scrollView.maximumZoomScale, scale == 0 ? 1 : scale))
        centerContentInitially(offset: offset)
    }

    private func centerContentInitially(offset: CGPoint) {
        layoutIfNeeded()
        let visible = scrollView.bounds.size
        let scaled = canvasSize.width * scrollView.zoomScale
        var target = CGPoint(x: (scaled - visible.width) / 2,
                             y: (canvasSize.height * scrollView.zoomScale - visible.height) / 2)
        target.x += offset.x
        target.y += offset.y
        target.x = max(0, min(target.x, max(0, scaled - visible.width)))
        scrollView.setContentOffset(target, animated: false)
    }

    /// The center of the currently visible canvas area, in content coords.
    var visibleCenterInContent: CGPoint {
        let visibleMid = CGPoint(x: scrollView.contentOffset.x + scrollView.bounds.width / 2,
                                 y: scrollView.contentOffset.y + scrollView.bounds.height / 2)
        return CGPoint(x: visibleMid.x / scrollView.zoomScale,
                       y: visibleMid.y / scrollView.zoomScale)
    }

    var currentZoom: CGFloat { scrollView.zoomScale }
    var currentOffset: CGPoint {
        let scaled = canvasSize.width * scrollView.zoomScale
        let visible = scrollView.bounds.size
        let base = CGPoint(x: (scaled - visible.width) / 2,
                           y: (canvasSize.height * scrollView.zoomScale - visible.height) / 2)
        return CGPoint(x: scrollView.contentOffset.x - base.x,
                       y: scrollView.contentOffset.y - base.y)
    }

    // MARK: - Adding tiles

    /// Adds a tile centered in the current viewport.
    func addTile(_ type: MJSTileType) {
        let tile = manager.addTile(type, at: visibleCenterInContent)
        haptic()
        // Briefly emphasize the newly added tile.
        if let node = nodes[tile.id] {
            node.animateLift()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) { node.animateSettle() }
        }
    }

    // MARK: - Gestures

    @objc private func handleDoubleTap(_ gr: UITapGestureRecognizer) {
        let target: CGFloat = scrollView.zoomScale > 1.05 ? 1.0 : 1.0
        scrollView.setZoomScale(target, animated: true)
    }

    @objc private func handleTap(_ gr: UITapGestureRecognizer) {
        let p = gr.location(in: contentView)
        if let node = hitTestNode(at: p) {
            manager.selectOnly(node.model.id)
            haptic()
        } else {
            manager.clearSelection()
        }
    }

    @objc private func handlePan(_ gr: UIPanGestureRecognizer) {
        let p = gr.location(in: contentView)
        switch gr.state {
        case .began:
            if let node = hitTestNode(at: p) {
                draggingNode = node
                didMoveDuringDrag = false
                if !manager.isSelected(node.model.id) {
                    manager.selectOnly(node.model.id)
                }
                manager.beginInteractiveMove()
                node.animateLift()
                liftSelectionNodes(except: node)
            } else {
                // Start marquee selection.
                marqueeStart = p
            }
        case .changed:
            let translation = gr.translation(in: contentView)
            gr.setTranslation(.zero, in: contentView)
            if draggingNode != nil {
                didMoveDuringDrag = true
                manager.moveSelection(by: translation)
                updateGuides()
            } else if let start = marqueeStart {
                updateMarquee(from: start, to: p)
            }
        case .ended, .cancelled:
            if let node = draggingNode {
                manager.endInteractiveMove()
                node.animateSettle()
                settleSelectionNodes(except: node)
                clearGuides()
                if didMoveDuringDrag { delegate?.canvasViewDidEdit(self) }
                draggingNode = nil
            } else if let start = marqueeStart {
                commitMarquee(from: start, to: p)
                marqueeStart = nil
                marqueeLayer.path = nil
            }
        default:
            break
        }
    }

    @objc private func handleLongPress(_ gr: UILongPressGestureRecognizer) {
        guard gr.state == .began else { return }
        let p = gr.location(in: contentView)
        if let node = hitTestNode(at: p) {
            manager.selectOnly(node.model.id)
            haptic()
            NotificationCenter.default.post(name: .mjsTileContextRequested,
                                            object: nil,
                                            userInfo: ["id": node.model.id])
        }
    }

    // MARK: - Marquee

    private func updateMarquee(from a: CGPoint, to b: CGPoint) {
        let rect = CGRect(x: min(a.x, b.x), y: min(a.y, b.y),
                          width: abs(a.x - b.x), height: abs(a.y - b.y))
        marqueeLayer.path = UIBezierPath(rect: rect).cgPath
    }

    private func commitMarquee(from a: CGPoint, to b: CGPoint) {
        let rect = CGRect(x: min(a.x, b.x), y: min(a.y, b.y),
                          width: abs(a.x - b.x), height: abs(a.y - b.y))
        guard rect.width > 4 || rect.height > 4 else {
            manager.clearSelection()
            return
        }
        let hit = manager.tiles.filter { rect.contains($0.center) }.map { $0.id }
        manager.setSelection(Set(hit))
        haptic()
    }

    // MARK: - Guides

    private func updateGuides() {
        guard guidesEnabled, let node = draggingNode else { return }
        let guides = manager.activeGuides(for: node.model.center, excluding: manager.selection)
        grid.verticalGuide = guides.vertical
        grid.horizontalGuide = guides.horizontal
    }

    private func clearGuides() {
        grid.verticalGuide = nil
        grid.horizontalGuide = nil
    }

    private func liftSelectionNodes(except node: MJSTileNodeView) {
        for id in manager.selection where id != node.model.id {
            nodes[id]?.animateLift()
        }
    }
    private func settleSelectionNodes(except node: MJSTileNodeView) {
        for id in manager.selection where id != node.model.id {
            nodes[id]?.animateSettle()
        }
    }

    // MARK: - Hit testing

    private func hitTestNode(at point: CGPoint) -> MJSTileNodeView? {
        // Topmost (highest z) first.
        for tile in manager.tiles.sorted(by: { $0.z > $1.z }) {
            if let node = nodes[tile.id], node.frame.contains(point) {
                return node
            }
        }
        return nil
    }

    private func haptic() {
        guard MJSSettingsService.shared.hapticsEnabled else { return }
        haptics.selectionChanged()
    }
}

// MARK: - Manager delegate (node reconciliation)

extension MJSCanvasView: MJSCanvasManagerDelegate {

    func canvasManagerDidChange(_ manager: MJSCanvasManager, reason: MJSCanvasChange) {
        switch reason {
        case .full:
            reconcileNodes()
            delegate?.canvasViewSelectionChanged(self)
        case .tilesMoved:
            syncPositions()
        case .selection:
            syncSelection()
            delegate?.canvasViewSelectionChanged(self)
        }
    }

    private func reconcileNodes() {
        let modelIDs = Set(manager.tiles.map { $0.id })
        // Remove gone nodes.
        for (id, node) in nodes where !modelIDs.contains(id) {
            node.removeFromSuperview()
            nodes[id] = nil
        }
        // Add / update, ordered by z.
        for tile in manager.tiles.sorted(by: { $0.z < $1.z }) {
            if let node = nodes[tile.id] {
                node.update(model: tile)
                contentView.bringSubviewToFront(node)
            } else {
                let node = MJSTileNodeView(model: tile)
                nodes[tile.id] = node
                contentView.addSubview(node)
            }
        }
        syncSelection()
    }

    private func syncPositions() {
        for tile in manager.tiles {
            nodes[tile.id]?.update(model: tile)
        }
    }

    private func syncSelection() {
        for (id, node) in nodes {
            node.isSelected = manager.isSelected(id)
        }
    }
}

// MARK: - ScrollView delegate (zoom/pan)

extension MJSCanvasView: UIScrollViewDelegate {
    func viewForZooming(in scrollView: UIScrollView) -> UIView? { contentView }
}

// MARK: - Gesture delegate

extension MJSCanvasView: UIGestureRecognizerDelegate {
    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer,
                           shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer) -> Bool {
        // Let the single-finger pan coexist with the scroll view's own
        // pan/pinch only when it's the scroll view's recognizers.
        return false
    }
}

extension Notification.Name {
    static let mjsTileContextRequested = Notification.Name("mjsTileContextRequested")
}
