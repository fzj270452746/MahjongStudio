//
//  MJSTileNodeView.swift
//  MahjongStudio
//
//  A single placed tile on the canvas. Hosts the vector-drawn tile and
//  drives interactive feedback:
//    • tap   -> press scale + shadow/highlight change
//    • drag  -> raised shadow + floating feel, settles back on release
//  Selection is shown with a jade accent ring.
//

import UIKit

final class MJSTileNodeView: UIView {

    private(set) var model: MJSPlacedTile
    private let tileLayer = MJSTileContentLayer()
    private let selectionRing = CAShapeLayer()

    var isSelected: Bool = false {
        didSet { updateSelection() }
    }

    /// 0 = resting, 1 = fully lifted (dragging).
    private var elevation: CGFloat = 0

    init(model: MJSPlacedTile) {
        self.model = model
        super.init(frame: CGRect(origin: .zero, size: MJSTileRenderer.nodeSize))
        backgroundColor = .clear
        layer.addSublayer(tileLayer)
        tileLayer.tileType = model.type
        tileLayer.contentsScale = UIScreen.main.scale

        selectionRing.fillColor = UIColor.clear.cgColor
        selectionRing.strokeColor = MJSTheme.jade.cgColor
        selectionRing.lineWidth = 2.5
        selectionRing.shadowColor = MJSTheme.jade.cgColor
        selectionRing.shadowRadius = 6
        selectionRing.shadowOpacity = 0.9
        selectionRing.shadowOffset = .zero
        selectionRing.opacity = 0
        layer.addSublayer(selectionRing)

        center = model.center
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func layoutSubviews() {
        super.layoutSubviews()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        tileLayer.frame = bounds
        tileLayer.elevation = elevation
        let faceRect = CGRect(x: 0, y: 0, width: bounds.width,
                              height: bounds.height - MJSTileMetrics.thickness)
        selectionRing.path = UIBezierPath(roundedRect: faceRect.insetBy(dx: -3, dy: -3),
                                          cornerRadius: MJSTileMetrics.cornerRadius + 3).cgPath
        CATransaction.commit()
    }

    func update(model: MJSPlacedTile) {
        let typeChanged = model.type != self.model.type
        self.model = model
        center = model.center
        if typeChanged {
            tileLayer.tileType = model.type
            tileLayer.setNeedsDisplay()
        }
    }

    private func updateSelection() {
        selectionRing.opacity = isSelected ? 1 : 0
    }

    // MARK: - Interaction feedback

    func animatePressDown() {
        UIView.animate(withDuration: 0.12, delay: 0, options: [.allowUserInteraction, .beginFromCurrentState]) {
            self.transform = CGAffineTransform(scaleX: 0.94, y: 0.94)
        }
        setElevation(0.25)
    }

    func animateLift() {
        UIView.animate(withDuration: 0.18, delay: 0,
                       usingSpringWithDamping: 0.6, initialSpringVelocity: 0.4,
                       options: [.allowUserInteraction, .beginFromCurrentState]) {
            self.transform = CGAffineTransform(scaleX: 1.08, y: 1.08)
        }
        setElevation(1.0)
    }

    func animateSettle() {
        UIView.animate(withDuration: 0.25, delay: 0,
                       usingSpringWithDamping: 0.7, initialSpringVelocity: 0.5,
                       options: [.allowUserInteraction, .beginFromCurrentState]) {
            self.transform = .identity
        }
        setElevation(0)
    }

    private func setElevation(_ value: CGFloat) {
        elevation = value
        CATransaction.begin()
        CATransaction.setAnimationDuration(0.2)
        tileLayer.elevation = value
        tileLayer.setNeedsDisplay()
        CATransaction.commit()
    }
}

/// CALayer that actually rasterizes the tile via MJSTileRenderer at the
/// current contentsScale, so it stays crisp under canvas zoom.
final class MJSTileContentLayer: CALayer {

    var tileType: MJSTileType = .c1
    var elevation: CGFloat = 0

    override func draw(in ctx: CGContext) {
        MJSTileRenderer.draw(tileType, in: ctx, bounds: bounds, elevation: elevation)
    }

    override func action(forKey event: String) -> CAAction? {
        // Disable implicit animations on redraw.
        return NSNull()
    }
}
