//
//  MJSPlacedTile.swift
//  MahjongStudio
//
//  Runtime model for one tile placed on the canvas. This is the in-memory
//  representation manipulated by the canvas manager and snapshotted for
//  undo/redo; it is mapped to/from the CoreData `PlacedTile` entity.
//

import UIKit

struct MJSPlacedTile: Equatable {

    /// Stable identity, survives reordering and persistence.
    let id: UUID
    var type: MJSTileType
    /// Center position in canvas (content) coordinates.
    var center: CGPoint
    /// Draw/order index — higher is on top.
    var z: Int
    /// Rotation in radians (reserved for future fan layouts; defaults 0).
    var rotation: CGFloat

    init(id: UUID = UUID(),
         type: MJSTileType,
         center: CGPoint,
         z: Int,
         rotation: CGFloat = 0) {
        self.id = id
        self.type = type
        self.center = center
        self.z = z
        self.rotation = rotation
    }

    static func == (lhs: MJSPlacedTile, rhs: MJSPlacedTile) -> Bool {
        lhs.id == rhs.id &&
        lhs.type == rhs.type &&
        lhs.center == rhs.center &&
        lhs.z == rhs.z &&
        lhs.rotation == rhs.rotation
    }
}

/// Canonical tile geometry. The aspect ratio matches a real mahjong tile
/// face; the renderer adds bottom thickness on top of this.
enum MJSTileMetrics {
    static let faceSize = CGSize(width: 64, height: 86)
    static let cornerRadius: CGFloat = 10
    /// Extra height drawn below the face to fake 3D thickness.
    static let thickness: CGFloat = 9
}
