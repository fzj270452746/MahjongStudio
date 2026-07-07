//
//  MJSProjectManager.swift
//  MahjongStudio
//
//  CRUD over projects, bridging CoreData managed objects and the value-type
//  MJSProject used by the rest of the app. Handles create, save, save-as,
//  duplicate, delete, favorite and note editing.
//

import CoreData
import UIKit

final class MJSProjectManager {

    static let shared = MJSProjectManager()
    private let storage = MJSStorageService.shared
    private var context: NSManagedObjectContext { storage.context }

    private init() {}

    // MARK: - Fetch

    /// All projects, favorites first, then most-recently-updated.
    func fetchAllProjects() -> [MJSProject] {
        let request = MJSProjectEntity.fetchRequest()
        request.sortDescriptors = [
            NSSortDescriptor(key: "isFavorite", ascending: false),
            NSSortDescriptor(key: "updatedAt", ascending: false),
        ]
        do {
            let entities = try context.fetch(request)
            return entities.map { project(from: $0) }
        } catch {
            assertionFailure("fetch failed: \(error)")
            return []
        }
    }

    private func entity(for id: UUID) -> MJSProjectEntity? {
        let request = MJSProjectEntity.fetchRequest()
        request.predicate = NSPredicate(format: "id == %@", id as CVarArg)
        request.fetchLimit = 1
        return try? context.fetch(request).first
    }

    // MARK: - Create

    @discardableResult
    func createProject(name: String) -> MJSProject {
        let entity = MJSProjectEntity(context: context)
        entity.id = UUID()
        entity.name = name
        let now = Date()
        entity.createdAt = now
        entity.updatedAt = now
        entity.isFavorite = false
        entity.note = nil
        entity.gridEnabled = MJSSettingsService.shared.gridEnabled
        entity.snapEnabled = MJSSettingsService.shared.snapEnabled
        entity.canvasScale = 1.0
        entity.canvasOffsetX = 0
        entity.canvasOffsetY = 0
        entity.tiles = []
        storage.saveContext()
        return project(from: entity)
    }

    // MARK: - Save

    /// Persists the full canvas state of `project`.
    func save(_ project: MJSProject) {
        guard let entity = entity(for: project.id) else { return }
        apply(project, to: entity, touchTimestamp: true)
        storage.saveContext()
    }

    /// Saves as a brand-new project (duplicate with a new id/name).
    @discardableResult
    func saveAsNew(_ project: MJSProject, name: String) -> MJSProject {
        let entity = MJSProjectEntity(context: context)
        entity.id = UUID()
        var copy = project
        copy.name = name
        let now = Date()
        entity.createdAt = now
        entity.updatedAt = now
        apply(copy, to: entity, touchTimestamp: false)
        storage.saveContext()
        return self.project(from: entity)
    }

    /// Duplicate an existing project verbatim with a "Copy" suffix.
    @discardableResult
    func duplicate(_ project: MJSProject) -> MJSProject {
        return saveAsNew(project, name: project.name + " Copy")
    }

    // MARK: - Mutators

    func rename(_ project: MJSProject, to name: String) {
        guard let entity = entity(for: project.id) else { return }
        entity.name = name
        entity.updatedAt = Date()
        storage.saveContext()
    }

    func setFavorite(_ project: MJSProject, favorite: Bool) {
        guard let entity = entity(for: project.id) else { return }
        entity.isFavorite = favorite
        storage.saveContext()
    }

    func setNote(_ project: MJSProject, note: String?) {
        guard let entity = entity(for: project.id) else { return }
        entity.note = note
        entity.updatedAt = Date()
        storage.saveContext()
    }

    func delete(_ project: MJSProject) {
        guard let entity = entity(for: project.id) else { return }
        context.delete(entity)
        storage.saveContext()
    }

    // MARK: - Mapping

    private func apply(_ project: MJSProject, to entity: MJSProjectEntity, touchTimestamp: Bool) {
        entity.name = project.name
        entity.isFavorite = project.isFavorite
        entity.note = project.note
        entity.gridEnabled = project.gridEnabled
        entity.snapEnabled = project.snapEnabled
        entity.canvasScale = Double(project.canvasScale)
        entity.canvasOffsetX = Double(project.canvasOffset.x)
        entity.canvasOffsetY = Double(project.canvasOffset.y)
        if touchTimestamp { entity.updatedAt = Date() }

        // Replace the tile set wholesale (simplest correct approach).
        for old in entity.tiles { context.delete(old) }
        var newSet = Set<MJSPlacedTileEntity>()
        for t in project.tiles {
            let te = MJSPlacedTileEntity(context: context)
            te.id = t.id
            te.typeRaw = t.type.rawValue
            te.x = Double(t.center.x)
            te.y = Double(t.center.y)
            te.z = Int32(t.z)
            te.rotation = Double(t.rotation)
            te.project = entity
            newSet.insert(te)
        }
        entity.tiles = newSet
    }

    private func project(from entity: MJSProjectEntity) -> MJSProject {
        let tiles: [MJSPlacedTile] = entity.tiles.compactMap { te in
            guard let type = MJSTileType(rawValue: te.typeRaw) else { return nil }
            return MJSPlacedTile(id: te.id,
                                 type: type,
                                 center: CGPoint(x: te.x, y: te.y),
                                 z: Int(te.z),
                                 rotation: CGFloat(te.rotation))
        }.sorted { $0.z < $1.z }

        return MJSProject(id: entity.id,
                          name: entity.name,
                          createdAt: entity.createdAt,
                          updatedAt: entity.updatedAt,
                          isFavorite: entity.isFavorite,
                          note: entity.note,
                          gridEnabled: entity.gridEnabled,
                          snapEnabled: entity.snapEnabled,
                          canvasScale: CGFloat(entity.canvasScale),
                          canvasOffset: CGPoint(x: entity.canvasOffsetX, y: entity.canvasOffsetY),
                          tiles: tiles)
    }
}
