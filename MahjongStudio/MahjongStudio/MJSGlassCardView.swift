//
//  MJSGlassCardView.swift
//  MahjongStudio
//
//  Reusable frosted-glass container with stroke, depth shadow and an
//  optional accent glow. Used for project cards, panels and toolbars.
//

import UIKit

final class MJSGlassCardView: UIView {

    private let blur = UIVisualEffectView(effect: UIBlurEffect(style: .systemUltraThinMaterialDark))
    private let fill = UIView()
    let contentView = UIView()

    var cornerRadius: CGFloat = MJSTheme.cornerLarge {
        didSet { applyCorner() }
    }

    override init(frame: CGRect) {
        super.init(frame: frame)
        configure()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        configure()
    }

    private func configure() {
        backgroundColor = .clear

        blur.translatesAutoresizingMaskIntoConstraints = false
        fill.translatesAutoresizingMaskIntoConstraints = false
        contentView.translatesAutoresizingMaskIntoConstraints = false
        fill.backgroundColor = MJSTheme.glassFill
        fill.isUserInteractionEnabled = false

        addSubview(blur)
        addSubview(fill)
        addSubview(contentView)

        NSLayoutConstraint.activate([
            blur.topAnchor.constraint(equalTo: topAnchor),
            blur.bottomAnchor.constraint(equalTo: bottomAnchor),
            blur.leadingAnchor.constraint(equalTo: leadingAnchor),
            blur.trailingAnchor.constraint(equalTo: trailingAnchor),

            fill.topAnchor.constraint(equalTo: topAnchor),
            fill.bottomAnchor.constraint(equalTo: bottomAnchor),
            fill.leadingAnchor.constraint(equalTo: leadingAnchor),
            fill.trailingAnchor.constraint(equalTo: trailingAnchor),

            contentView.topAnchor.constraint(equalTo: topAnchor),
            contentView.bottomAnchor.constraint(equalTo: bottomAnchor),
            contentView.leadingAnchor.constraint(equalTo: leadingAnchor),
            contentView.trailingAnchor.constraint(equalTo: trailingAnchor),
        ])

        layer.borderWidth = 1
        layer.borderColor = MJSTheme.glassStroke.cgColor
        MJSTheme.applyCardShadow(layer)
        applyCorner()
    }

    private func applyCorner() {
        layer.cornerRadius = cornerRadius
        layer.cornerCurve = .continuous
        blur.layer.cornerRadius = cornerRadius
        blur.layer.cornerCurve = .continuous
        blur.clipsToBounds = true
        fill.layer.cornerRadius = cornerRadius
        fill.layer.cornerCurve = .continuous
        fill.clipsToBounds = true
    }

    func setGlow(_ color: UIColor?, intensity: CGFloat = 1.0) {
        if let color = color {
            MJSTheme.applyGlow(layer, color: color, intensity: intensity)
        } else {
            MJSTheme.applyCardShadow(layer)
        }
    }
}
