//
//  MJSSettingsService.swift
//  MahjongStudio
//
//  App-wide preferences persisted in UserDefaults. Per-project canvas
//  settings (grid/snap) live on the Project entity; these are the global
//  defaults applied to new projects and editor-wide toggles.
//

import Foundation

final class MJSSettingsService {

    static let shared = MJSSettingsService()
    private let defaults = UserDefaults.standard

    private enum Key {
        static let gridEnabled = "mjs.grid.enabled"
        static let snapEnabled = "mjs.snap.enabled"
        static let guidesEnabled = "mjs.guides.enabled"
        static let hapticsEnabled = "mjs.haptics.enabled"
        static let autosaveEnabled = "mjs.autosave.enabled"
    }

    private init() {
        defaults.register(defaults: [
            Key.gridEnabled: true,
            Key.snapEnabled: true,
            Key.guidesEnabled: true,
            Key.hapticsEnabled: true,
            Key.autosaveEnabled: true,
        ])
    }

    var gridEnabled: Bool {
        get { defaults.bool(forKey: Key.gridEnabled) }
        set { defaults.set(newValue, forKey: Key.gridEnabled) }
    }
    var snapEnabled: Bool {
        get { defaults.bool(forKey: Key.snapEnabled) }
        set { defaults.set(newValue, forKey: Key.snapEnabled) }
    }
    var guidesEnabled: Bool {
        get { defaults.bool(forKey: Key.guidesEnabled) }
        set { defaults.set(newValue, forKey: Key.guidesEnabled) }
    }
    var hapticsEnabled: Bool {
        get { defaults.bool(forKey: Key.hapticsEnabled) }
        set { defaults.set(newValue, forKey: Key.hapticsEnabled) }
    }
    var autosaveEnabled: Bool {
        get { defaults.bool(forKey: Key.autosaveEnabled) }
        set { defaults.set(newValue, forKey: Key.autosaveEnabled) }
    }
}
