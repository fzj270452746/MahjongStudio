//
//  MJSTileType.swift
//  MahjongStudio
//
//  The standard 34-tile mahjong set: three numeric suits (1-9 each) plus
//  the four winds and three dragons. Each case carries enough metadata for
//  the renderer to draw it purely with vectors — no image assets.
//

import UIKit

/// Suit families. Kept stable for persistence (raw String).
enum MJSSuit: String, CaseIterable {
    case characters   // 萬 — wan
    case bamboo       // 條 — tiao
    case dots         // 筒 — tong
    case wind         // 東南西北
    case dragon       // 中發白
}

/// A single distinct tile face. The raw value is the persistence key.
enum MJSTileType: String, CaseIterable {
    // Characters (萬)
    case c1, c2, c3, c4, c5, c6, c7, c8, c9
    // Bamboo (條)
    case b1, b2, b3, b4, b5, b6, b7, b8, b9
    // Dots (筒)
    case d1, d2, d3, d4, d5, d6, d7, d8, d9
    // Winds
    case windEast, windSouth, windWest, windNorth
    // Dragons
    case dragonRed, dragonGreen, dragonWhite

    // MARK: - Classification

    var suit: MJSSuit {
        switch self {
        case .c1, .c2, .c3, .c4, .c5, .c6, .c7, .c8, .c9: return .characters
        case .b1, .b2, .b3, .b4, .b5, .b6, .b7, .b8, .b9: return .bamboo
        case .d1, .d2, .d3, .d4, .d5, .d6, .d7, .d8, .d9: return .dots
        case .windEast, .windSouth, .windWest, .windNorth: return .wind
        case .dragonRed, .dragonGreen, .dragonWhite: return .dragon
        }
    }

    /// 1...9 for numeric suits, nil for honors.
    var rank: Int? {
        switch self {
        case .c1, .b1, .d1: return 1
        case .c2, .b2, .d2: return 2
        case .c3, .b3, .d3: return 3
        case .c4, .b4, .d4: return 4
        case .c5, .b5, .d5: return 5
        case .c6, .b6, .d6: return 6
        case .c7, .b7, .d7: return 7
        case .c8, .b8, .d8: return 8
        case .c9, .b9, .d9: return 9
        default: return nil
        }
    }

    // MARK: - Display

    /// Short English label used in the tile library grid.
    var shortLabel: String {
        switch suit {
        case .characters: return "\(rank ?? 0) Wan"
        case .bamboo: return "\(rank ?? 0) Bam"
        case .dots: return "\(rank ?? 0) Dot"
        case .wind:
            switch self {
            case .windEast: return "East"
            case .windSouth: return "South"
            case .windWest: return "West"
            case .windNorth: return "North"
            default: return ""
            }
        case .dragon:
            switch self {
            case .dragonRed: return "Red"
            case .dragonGreen: return "Green"
            case .dragonWhite: return "White"
            default: return ""
            }
        }
    }

    /// The CJK glyph drawn (as a vector path) on honor / character tiles.
    /// Numeric bamboo and dots are drawn geometrically, so they return nil.
    var honorGlyph: String? {
        switch self {
        case .windEast: return "東"
        case .windSouth: return "南"
        case .windWest: return "西"
        case .windNorth: return "北"
        case .dragonRed: return "中"
        case .dragonGreen: return "發"
        case .dragonWhite: return nil   // drawn as a hollow framed rectangle
        default: return nil
        }
    }

    /// The 萬 character drawn beneath the numeral on character tiles.
    static let wanGlyph = "萬"

    /// CJK numerals for the character suit (一..九).
    var chineseNumeral: String? {
        guard suit == .characters, let r = rank else { return nil }
        let numerals = ["一", "二", "三", "四", "五", "六", "七", "八", "九"]
        return numerals[r - 1]
    }

    // MARK: - Library ordering

    /// All tiles grouped by suit, in canonical order, for the library UI.
    static var librarySections: [(title: String, tiles: [MJSTileType])] {
        [
            ("Characters", [.c1, .c2, .c3, .c4, .c5, .c6, .c7, .c8, .c9]),
            ("Bamboo", [.b1, .b2, .b3, .b4, .b5, .b6, .b7, .b8, .b9]),
            ("Dots", [.d1, .d2, .d3, .d4, .d5, .d6, .d7, .d8, .d9]),
            ("Winds", [.windEast, .windSouth, .windWest, .windNorth]),
            ("Dragons", [.dragonRed, .dragonGreen, .dragonWhite]),
        ]
    }
}
