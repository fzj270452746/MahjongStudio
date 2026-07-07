//
//  MJSStorageService.swift
//  MahjongStudio
//
//  CoreData stack built entirely in code (no .xcdatamodeld asset), so the
//  whole persistence layer ships as Swift. Defines two entities:
//
//    Project (id, name, createdAt, updatedAt, isFavorite, note,
//             gridEnabled, snapEnabled, canvasScale, canvasOffsetX/Y)
//    PlacedTile (id, typeRaw, x, y, z, rotation) -> belongs to Project
//
//  Everything runs offline on a local SQLite store.
//

import CoreData
import UIKit

final class MJSStorageService {

    static let shared = MJSStorageService()

    let container: NSPersistentContainer

    var context: NSManagedObjectContext { container.viewContext }

    private init() {
        let model = MJSStorageService.makeModel()
        container = NSPersistentContainer(name: "MahjongStudio", managedObjectModel: model)
        container.loadPersistentStores { _, error in
            if let error = error {
                // Local store only; surface loudly in debug but don't crash release.
                assertionFailure("CoreData load failed: \(error)")
            }
        }
        container.viewContext.automaticallyMergesChangesFromParent = true
        container.viewContext.mergePolicy = NSMergeByPropertyObjectTrumpMergePolicy
    }

    // MARK: - Model

    private static func makeModel() -> NSManagedObjectModel {
        let model = NSManagedObjectModel()

        // Project entity
        let project = NSEntityDescription()
        project.name = "Project"
        project.managedObjectClassName = NSStringFromClass(MJSProjectEntity.self)

        // PlacedTile entity
        let tile = NSEntityDescription()
        tile.name = "PlacedTile"
        tile.managedObjectClassName = NSStringFromClass(MJSPlacedTileEntity.self)

        func attr(_ name: String, _ type: NSAttributeType, optional: Bool = false, def: Any? = nil) -> NSAttributeDescription {
            let a = NSAttributeDescription()
            a.name = name
            a.attributeType = type
            a.isOptional = optional
            if let def = def { a.defaultValue = def }
            return a
        }

        project.properties = [
            attr("id", .UUIDAttributeType),
            attr("name", .stringAttributeType, def: "Untitled"),
            attr("createdAt", .dateAttributeType, def: Date()),
            attr("updatedAt", .dateAttributeType, def: Date()),
            attr("isFavorite", .booleanAttributeType, def: false),
            attr("note", .stringAttributeType, optional: true),
            attr("gridEnabled", .booleanAttributeType, def: true),
            attr("snapEnabled", .booleanAttributeType, def: true),
            attr("canvasScale", .doubleAttributeType, def: 1.0),
            attr("canvasOffsetX", .doubleAttributeType, def: 0.0),
            attr("canvasOffsetY", .doubleAttributeType, def: 0.0),
        ]

        tile.properties = [
            attr("id", .UUIDAttributeType),
            attr("typeRaw", .stringAttributeType, def: "c1"),
            attr("x", .doubleAttributeType, def: 0.0),
            attr("y", .doubleAttributeType, def: 0.0),
            attr("z", .integer32AttributeType, def: 0),
            attr("rotation", .doubleAttributeType, def: 0.0),
        ]

        // Relationships: project.tiles <->> tile.project
        let tilesRel = NSRelationshipDescription()
        tilesRel.name = "tiles"
        tilesRel.destinationEntity = tile
        tilesRel.minCount = 0
        tilesRel.maxCount = 0 // to-many
        tilesRel.deleteRule = .cascadeDeleteRule
        tilesRel.isOptional = true

        let projectRel = NSRelationshipDescription()
        projectRel.name = "project"
        projectRel.destinationEntity = project
        projectRel.minCount = 0
        projectRel.maxCount = 1
        projectRel.deleteRule = .nullifyDeleteRule
        projectRel.isOptional = true

        tilesRel.inverseRelationship = projectRel
        projectRel.inverseRelationship = tilesRel

        project.properties.append(tilesRel)
        tile.properties.append(projectRel)

        model.entities = [project, tile]
        return model
    }

    // MARK: - Saving

    func saveContext() {
        guard context.hasChanges else { return }
        do {
            try context.save()
        } catch {
            assertionFailure("CoreData save failed: \(error)")
        }
    }
}

// MARK: - Managed object subclasses

final class MJSProjectEntity: NSManagedObject {
    @NSManaged var id: UUID
    @NSManaged var name: String
    @NSManaged var createdAt: Date
    @NSManaged var updatedAt: Date
    @NSManaged var isFavorite: Bool
    @NSManaged var note: String?
    @NSManaged var gridEnabled: Bool
    @NSManaged var snapEnabled: Bool
    @NSManaged var canvasScale: Double
    @NSManaged var canvasOffsetX: Double
    @NSManaged var canvasOffsetY: Double
    @NSManaged var tiles: Set<MJSPlacedTileEntity>
}

extension MJSProjectEntity {
    static func fetchRequest() -> NSFetchRequest<MJSProjectEntity> {
        NSFetchRequest<MJSProjectEntity>(entityName: "Project")
    }
}

final class MJSPlacedTileEntity: NSManagedObject {
    @NSManaged var id: UUID
    @NSManaged var typeRaw: String
    @NSManaged var x: Double
    @NSManaged var y: Double
    @NSManaged var z: Int32
    @NSManaged var rotation: Double
    @NSManaged var project: MJSProjectEntity?
}

extension MJSPlacedTileEntity {
    static func fetchRequest() -> NSFetchRequest<MJSPlacedTileEntity> {
        NSFetchRequest<MJSPlacedTileEntity>(entityName: "PlacedTile")
    }
}
