//
//  MJSProject.swift
//  MahjongStudio
//
//  Plain-value snapshot of a project, decoupled from CoreData so the UI and
//  canvas operate on value types. MJSProjectManager maps these to/from the
//  managed objects.
//

import UIKit

struct MJSProject {
    let id: UUID
    var name: String
    var createdAt: Date
    var updatedAt: Date
    var isFavorite: Bool
    var note: String?
    var gridEnabled: Bool
    var snapEnabled: Bool
    var canvasScale: CGFloat
    var canvasOffset: CGPoint
    var tiles: [MJSPlacedTile]

    var tileCount: Int { tiles.count }
}
