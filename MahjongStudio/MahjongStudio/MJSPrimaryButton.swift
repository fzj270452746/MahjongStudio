//
//  MJSPrimaryButton.swift
//  MahjongStudio
//
//  Gradient, glowing CTA button with a press animation. Used for the
//  main actions (New Project, Export, Save).
//

import UIKit

final class MJSPrimaryButton: UIControl {

    enum Style { case jade, gold, glass, danger }

    private let gradient = CAGradientLayer()
    private let titleLabel = UILabel()
    private let iconView = UIImageView()
    private let stack = UIStackView()
    private let style: Style

    init(title: String, systemIcon: String? = nil, style: Style = .jade) {
        self.style = style
        super.init(frame: .zero)
        configure(title: title, systemIcon: systemIcon)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    private func configure(title: String, systemIcon: String?) {
        layer.cornerRadius = MJSTheme.cornerMedium
        layer.cornerCurve = .continuous
        clipsToBounds = false

        switch style {
        case .jade:
            gradient.colors = MJSTheme.accentGradient()
        case .gold:
            gradient.colors = MJSTheme.goldGradient()
        case .glass:
            gradient.colors = [MJSTheme.glassFill.cgColor, MJSTheme.glassFill.cgColor]
        case .danger:
            gradient.colors = [MJSTheme.cinnabar.cgColor, UIColor(red: 0.55, green: 0.12, blue: 0.11, alpha: 1).cgColor]
        }
        gradient.startPoint = CGPoint(x: 0, y: 0)
        gradient.endPoint = CGPoint(x: 1, y: 1)
        gradient.cornerRadius = MJSTheme.cornerMedium
        layer.insertSublayer(gradient, at: 0)

        if style == .glass {
            layer.borderWidth = 1
            layer.borderColor = MJSTheme.glassStroke.cgColor
        } else {
            let glowColor = style == .danger ? MJSTheme.cinnabar : (style == .gold ? MJSTheme.gold : MJSTheme.jade)
            MJSTheme.applyGlow(layer, color: glowColor, intensity: 0.8)
        }

        stack.axis = .horizontal
        stack.alignment = .center
        stack.spacing = 8
        stack.isUserInteractionEnabled = false
        stack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(stack)

        if let systemIcon = systemIcon {
            iconView.image = UIImage(systemName: systemIcon)?.withRenderingMode(.alwaysTemplate)
            iconView.tintColor = style == .glass ? MJSTheme.textPrimary : .white
            iconView.contentMode = .scaleAspectFit
            stack.addArrangedSubview(iconView)
        }

        titleLabel.text = title
        titleLabel.font = MJSTheme.titleFont(16)
        titleLabel.textColor = style == .glass ? MJSTheme.textPrimary : .white
        stack.addArrangedSubview(titleLabel)

        NSLayoutConstraint.activate([
            stack.centerXAnchor.constraint(equalTo: centerXAnchor),
            stack.centerYAnchor.constraint(equalTo: centerYAnchor),
            heightAnchor.constraint(greaterThanOrEqualToConstant: 52),
        ])
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        gradient.frame = bounds
    }

    override var isHighlighted: Bool {
        didSet { animatePress(isHighlighted) }
    }

    private func animatePress(_ pressed: Bool) {
        UIView.animate(withDuration: 0.18, delay: 0, options: [.allowUserInteraction, .beginFromCurrentState]) {
            self.transform = pressed ? CGAffineTransform(scaleX: 0.96, y: 0.96) : .identity
            self.alpha = pressed ? 0.92 : 1.0
        }
    }
}
