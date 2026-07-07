//
//  MJSTheme.swift
//  MahjongStudio
//
//  Single source of truth for the visual language: a dark, game-lobby
//  aesthetic with deep jade/gold accents, glassmorphism and depth.
//  No asset images — every color and gradient is defined in code.
//

import UIKit

enum MJSTheme {

    // MARK: - Palette

    /// Deep background tones used by the animated gradient backdrop.
    static let backgroundTop = UIColor(red: 0.05, green: 0.07, blue: 0.10, alpha: 1.0)
    static let backgroundMid = UIColor(red: 0.06, green: 0.11, blue: 0.13, alpha: 1.0)
    static let backgroundBottom = UIColor(red: 0.03, green: 0.05, blue: 0.07, alpha: 1.0)

    /// Jade — the brand's primary accent.
    static let jade = UIColor(red: 0.16, green: 0.78, blue: 0.62, alpha: 1.0)
    static let jadeDeep = UIColor(red: 0.06, green: 0.45, blue: 0.40, alpha: 1.0)

    /// Gold — secondary accent for highlights and CTAs.
    static let gold = UIColor(red: 0.96, green: 0.79, blue: 0.40, alpha: 1.0)
    static let goldDeep = UIColor(red: 0.78, green: 0.56, blue: 0.18, alpha: 1.0)

    /// Imperial red used on the 中 tile and destructive actions.
    static let cinnabar = UIColor(red: 0.86, green: 0.22, blue: 0.20, alpha: 1.0)

    static let textPrimary = UIColor(white: 0.97, alpha: 1.0)
    static let textSecondary = UIColor(white: 0.70, alpha: 1.0)
    static let textTertiary = UIColor(white: 0.50, alpha: 1.0)

    /// Frosted card fill (used with a blur behind it).
    static let glassFill = UIColor(white: 1.0, alpha: 0.06)
    static let glassStroke = UIColor(white: 1.0, alpha: 0.14)
    static let hairline = UIColor(white: 1.0, alpha: 0.08)

    // MARK: - Metrics

    static let cornerLarge: CGFloat = 22
    static let cornerMedium: CGFloat = 16
    static let cornerSmall: CGFloat = 10
    static let spacing: CGFloat = 16

    // MARK: - Typography

    static func displayFont(_ size: CGFloat) -> UIFont {
        UIFont.systemFont(ofSize: size, weight: .heavy)
    }
    static func titleFont(_ size: CGFloat) -> UIFont {
        UIFont.systemFont(ofSize: size, weight: .bold)
    }
    static func bodyFont(_ size: CGFloat) -> UIFont {
        UIFont.systemFont(ofSize: size, weight: .medium)
    }
    static func monoFont(_ size: CGFloat) -> UIFont {
        UIFont.monospacedDigitSystemFont(ofSize: size, weight: .semibold)
    }

    // MARK: - Gradients

    static func accentGradient() -> [CGColor] {
        [jade.cgColor, jadeDeep.cgColor]
    }
    static func goldGradient() -> [CGColor] {
        [gold.cgColor, goldDeep.cgColor]
    }

    // MARK: - Shadows

    static func applyCardShadow(_ layer: CALayer, intensity: CGFloat = 1.0) {
        layer.shadowColor = UIColor.black.cgColor
        layer.shadowOpacity = Float(0.45 * intensity)
        layer.shadowRadius = 18 * intensity
        layer.shadowOffset = CGSize(width: 0, height: 10 * intensity)
    }

    /// Accent glow used behind primary buttons / selected cards.
    static func applyGlow(_ layer: CALayer, color: UIColor, intensity: CGFloat = 1.0) {
        layer.shadowColor = color.cgColor
        layer.shadowOpacity = Float(0.7 * intensity)
        layer.shadowRadius = 16 * intensity
        layer.shadowOffset = .zero
    }
}
