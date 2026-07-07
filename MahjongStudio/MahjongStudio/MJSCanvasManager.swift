//
//  MJSCanvasManager.swift
//  MahjongStudio
//
//  In-memory model of the canvas editing session. Owns the tile list, the
//  selection set, the undo/redo snapshot stacks and the snapping math.
//  The view controller observes it via the delegate and re-syncs node views.
//
//  Undo/redo uses full state snapshots — simple and robust for a layout
//  editor where the tile count stays modest.
//

import UIKit

protocol MJSCanvasManagerDelegate: AnyObject {
    func canvasManagerDidChange(_ manager: MJSCanvasManager, reason: MJSCanvasChange)
}

enum MJSCanvasChange {
    case full          // wholesale change (load, undo, clear) — rebuild all nodes
    case tilesMoved    // positions only
    case selection     // selection set only
}

final class MJSCanvasManager {

    weak var delegate: MJSCanvasManagerDelegate?

    private(set) var tiles: [MJSPlacedTile] = []
    private(set) var selection: Set<UUID> = []

    private var undoStack: [[MJSPlacedTile]] = []
    private var redoStack: [[MJSPlacedTile]] = []
    private let maxHistory = 100

    /// Grid spacing in canvas coordinates; also the snap step.
    let gridSpacing: CGFloat = 32
    var snapEnabled = true
    /// Distance (pts) within which edge/center snapping engages.
    private let snapThreshold: CGFloat = 8

    private var nextZ: Int = 0

    // MARK: - Loading

    func load(tiles: [MJSPlacedTile]) {
        self.tiles = tiles.sorted { $0.z < $1.z }
        nextZ = (tiles.map { $0.z }.max() ?? -1) + 1
        selection.removeAll()
        undoStack.removeAll()
        redoStack.removeAll()
        delegate?.canvasManagerDidChange(self, reason: .full)
    }

    // MARK: - History helpers

    var canUndo: Bool { !undoStack.isEmpty }
    var canRedo: Bool { !redoStack.isEmpty }

    private func pushHistory() {
        undoStack.append(tiles)
        if undoStack.count > maxHistory { undoStack.removeFirst() }
        redoStack.removeAll()
    }

    func undo() {
        guard let prev = undoStack.popLast() else { return }
        redoStack.append(tiles)
        tiles = prev
        pruneSelection()
        delegate?.canvasManagerDidChange(self, reason: .full)
    }

    func redo() {
        guard let next = redoStack.popLast() else { return }
        undoStack.append(tiles)
        tiles = next
        pruneSelection()
        delegate?.canvasManagerDidChange(self, reason: .full)
    }

    private func pruneSelection() {
        let ids = Set(tiles.map { $0.id })
        selection = selection.intersection(ids)
    }

    // MARK: - Add / remove

    @discardableResult
    func addTile(_ type: MJSTileType, at center: CGPoint) -> MJSPlacedTile {
        pushHistory()
        let snapped = snapEnabled ? snappedPoint(center, excluding: nil) : center
        let tile = MJSPlacedTile(type: type, center: snapped, z: nextZ)
        nextZ += 1
        tiles.append(tile)
        delegate?.canvasManagerDidChange(self, reason: .full)
        return tile
    }

    func deleteSelected() {
        guard !selection.isEmpty else { return }
        pushHistory()
        tiles.removeAll { selection.contains($0.id) }
        selection.removeAll()
        delegate?.canvasManagerDidChange(self, reason: .full)
    }

    func delete(id: UUID) {
        pushHistory()
        tiles.removeAll { $0.id == id }
        selection.remove(id)
        delegate?.canvasManagerDidChange(self, reason: .full)
    }

    func clearAll() {
        guard !tiles.isEmpty else { return }
        pushHistory()
        tiles.removeAll()
        selection.removeAll()
        delegate?.canvasManagerDidChange(self, reason: .full)
    }

    // MARK: - Duplicate

    /// Copies the current selection (or a single tile) with a small offset.
    func duplicateSelected() {
        let toCopy = tiles.filter { selection.contains($0.id) }
        guard !toCopy.isEmpty else { return }
        pushHistory()
        let offset = CGPoint(x: gridSpacing, y: gridSpacing)
        var newSelection = Set<UUID>()
        for t in toCopy.sorted(by: { $0.z < $1.z }) {
            let copy = MJSPlacedTile(type: t.type,
                                     center: CGPoint(x: t.center.x + offset.x,
                                                     y: t.center.y + offset.y),
                                     z: nextZ)
            nextZ += 1
            tiles.append(copy)
            newSelection.insert(copy.id)
        }
        selection = newSelection
        delegate?.canvasManagerDidChange(self, reason: .full)
    }

    func duplicate(id: UUID) {
        guard let t = tiles.first(where: { $0.id == id }) else { return }
        pushHistory()
        let copy = MJSPlacedTile(type: t.type,
                                 center: CGPoint(x: t.center.x + gridSpacing,
                                                 y: t.center.y + gridSpacing),
                                 z: nextZ)
        nextZ += 1
        tiles.append(copy)
        selection = [copy.id]
        delegate?.canvasManagerDidChange(self, reason: .full)
    }

    // MARK: - Selection

    func isSelected(_ id: UUID) -> Bool { selection.contains(id) }

    func setSelection(_ ids: Set<UUID>) {
        selection = ids
        delegate?.canvasManagerDidChange(self, reason: .selection)
    }

    func toggleSelection(_ id: UUID) {
        if selection.contains(id) { selection.remove(id) } else { selection.insert(id) }
        delegate?.canvasManagerDidChange(self, reason: .selection)
    }

    func selectOnly(_ id: UUID) {
        selection = [id]
        delegate?.canvasManagerDidChange(self, reason: .selection)
    }

    func clearSelection() {
        guard !selection.isEmpty else { return }
        selection.removeAll()
        delegate?.canvasManagerDidChange(self, reason: .selection)
    }

    func selectAll() {
        selection = Set(tiles.map { $0.id })
        delegate?.canvasManagerDidChange(self, reason: .selection)
    }

    // MARK: - Z order

    func bringToFront(id: UUID) {
        guard let idx = tiles.firstIndex(where: { $0.id == id }) else { return }
        pushHistory()
        tiles[idx].z = nextZ
        nextZ += 1
        tiles.sort { $0.z < $1.z }
        delegate?.canvasManagerDidChange(self, reason: .full)
    }

    func sendToBack(id: UUID) {
        guard let idx = tiles.firstIndex(where: { $0.id == id }) else { return }
        pushHistory()
        let minZ = (tiles.map { $0.z }.min() ?? 0) - 1
        tiles[idx].z = minZ
        tiles.sort { $0.z < $1.z }
        delegate?.canvasManagerDidChange(self, reason: .full)
    }

    // MARK: - Movement

    /// Marks the start of an interactive drag so a single history entry
    /// covers the whole gesture.
    func beginInteractiveMove() {
        pushHistory()
    }

    /// Moves the active drag set by a delta (no history; already pushed).
    func moveSelection(by delta: CGPoint) {
        for i in tiles.indices where selection.contains(tiles[i].id) {
            tiles[i].center.x += delta.x
            tiles[i].center.y += delta.y
        }
        delegate?.canvasManagerDidChange(self, reason: .tilesMoved)
    }

    func moveTile(id: UUID, by delta: CGPoint) {
        guard let i = tiles.firstIndex(where: { $0.id == id }) else { return }
        tiles[i].center.x += delta.x
        tiles[i].center.y += delta.y
        delegate?.canvasManagerDidChange(self, reason: .tilesMoved)
    }

    /// Finalizes a drag by snapping the moved tiles.
    func endInteractiveMove() {
        guard snapEnabled else {
            delegate?.canvasManagerDidChange(self, reason: .tilesMoved)
            return
        }
        // Snap the primary moved tile, apply the same correction to the rest.
        let moving = tiles.filter { selection.contains($0.id) }
        guard let anchor = moving.first else { return }
        let snapped = snappedPoint(anchor.center, excluding: selection)
        let correction = CGPoint(x: snapped.x - anchor.center.x,
                                 y: snapped.y - anchor.center.y)
        for i in tiles.indices where selection.contains(tiles[i].id) {
            tiles[i].center.x += correction.x
            tiles[i].center.y += correction.y
        }
        delegate?.canvasManagerDidChange(self, reason: .tilesMoved)
    }

    // MARK: - Snapping

    struct MJSGuides {
        var vertical: CGFloat?    // x coordinate of an active vertical guide
        var horizontal: CGFloat?  // y coordinate of an active horizontal guide
    }

    /// Computes guide lines for the current anchor without mutating state.
    func activeGuides(for center: CGPoint, excluding ids: Set<UUID>?) -> MJSGuides {
        var guides = MJSGuides()
        for t in tiles {
            if let ids = ids, ids.contains(t.id) { continue }
            if abs(t.center.x - center.x) < snapThreshold { guides.vertical = t.center.x }
            if abs(t.center.y - center.y) < snapThreshold { guides.horizontal = t.center.y }
        }
        return guides
    }

    /// Snaps to: other tiles' centers/edges first, then the grid.
    private func snappedPoint(_ point: CGPoint, excluding ids: Set<UUID>?) -> CGPoint {
        var result = point
        let tileW = MJSTileMetrics.faceSize.width
        let tileH = MJSTileMetrics.faceSize.height

        var bestDX: CGFloat = snapThreshold
        var bestDY: CGFloat = snapThreshold

        for t in tiles {
            if let ids = ids, ids.contains(t.id) { continue }
            // Center alignment.
            let dxc = abs(t.center.x - point.x)
            if dxc < bestDX { bestDX = dxc; result.x = t.center.x }
            let dyc = abs(t.center.y - point.y)
            if dyc < bestDY { bestDY = dyc; result.y = t.center.y }
            // Edge-to-edge (side by side / stacked).
            for candidate in [t.center.x - tileW, t.center.x + tileW] {
                let d = abs(candidate - point.x)
                if d < bestDX { bestDX = d; result.x = candidate }
            }
            for candidate in [t.center.y - tileH, t.center.y + tileH] {
                let d = abs(candidate - point.y)
                if d < bestDY { bestDY = d; result.y = candidate }
            }
        }

        // Fall back to grid snapping on any axis that didn't snap to a tile.
        if bestDX >= snapThreshold {
            result.x = (point.x / gridSpacing).rounded() * gridSpacing
        }
        if bestDY >= snapThreshold {
            result.y = (point.y / gridSpacing).rounded() * gridSpacing
        }
        return result
    }
}
