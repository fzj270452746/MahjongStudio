//
//  MJSGradientBackgroundView.swift
//  MahjongStudio
//
//  Animated, depth-rich gradient backdrop used across the app to avoid
//  flat white surfaces. Combines a base diagonal gradient with two slowly
//  drifting radial "light" blobs for a premium game-lobby feel.
//

import UIKit

final class MJSGradientBackgroundView: UIView {

    override class var layerClass: AnyClass { CAGradientLayer.self }

    private var gradientLayer: CAGradientLayer { layer as! CAGradientLayer }
    private let blobA = CAGradientLayer()
    private let blobB = CAGradientLayer()
    private var animating = false

    override init(frame: CGRect) {
        super.init(frame: frame)
        configure()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        configure()
    }

    private func configure() {
        gradientLayer.colors = [
            MJSTheme.backgroundTop.cgColor,
            MJSTheme.backgroundMid.cgColor,
            MJSTheme.backgroundBottom.cgColor
        ]
        gradientLayer.locations = [0.0, 0.5, 1.0]
        gradientLayer.startPoint = CGPoint(x: 0.0, y: 0.0)
        gradientLayer.endPoint = CGPoint(x: 1.0, y: 1.0)

        configureBlob(blobA, color: MJSTheme.jade.withAlphaComponent(0.30))
        configureBlob(blobB, color: MJSTheme.gold.withAlphaComponent(0.18))
        layer.addSublayer(blobA)
        layer.addSublayer(blobB)
    }

    private func configureBlob(_ blob: CAGradientLayer, color: UIColor) {
        blob.type = .radial
        blob.colors = [color.cgColor, color.withAlphaComponent(0.0).cgColor]
        blob.locations = [0.0, 1.0]
        blob.startPoint = CGPoint(x: 0.5, y: 0.5)
        blob.endPoint = CGPoint(x: 1.0, y: 1.0)
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        let s = max(bounds.width, bounds.height) * 1.3
        blobA.bounds = CGRect(x: 0, y: 0, width: s, height: s)
        blobB.bounds = CGRect(x: 0, y: 0, width: s * 0.9, height: s * 0.9)
        blobA.position = CGPoint(x: bounds.width * 0.15, y: bounds.height * 0.12)
        blobB.position = CGPoint(x: bounds.width * 0.9, y: bounds.height * 0.85)
        CATransaction.commit()
    }

    func startAnimating() {
        guard !animating else { return }
        animating = true
        addDrift(to: blobA, dx: 60, dy: 40, duration: 14)
        addDrift(to: blobB, dx: -50, dy: -36, duration: 18)
    }

    private func addDrift(to layer: CALayer, dx: CGFloat, dy: CGFloat, duration: CFTimeInterval) {
        let anim = CABasicAnimation(keyPath: "position")
        anim.fromValue = NSValue(cgPoint: layer.position)
        anim.toValue = NSValue(cgPoint: CGPoint(x: layer.position.x + dx, y: layer.position.y + dy))
        anim.duration = duration
        anim.autoreverses = true
        anim.repeatCount = .infinity
        anim.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
        layer.add(anim, forKey: "drift")
    }
}
