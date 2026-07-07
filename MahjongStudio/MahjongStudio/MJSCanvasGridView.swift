//
//  MJSCanvasGridView.swift
//  MahjongStudio
//
//  Draws the canvas backdrop: a soft grid, center crosshair and any active
//  alignment guides. Lives inside the scroll view's zoomed content view so
//  it scales with the layout.
//

import UIKit

final class MJSCanvasGridView: UIView {

    var gridSpacing: CGFloat = 32 { didSet { setNeedsDisplay() } }
    var showGrid: Bool = true { didSet { setNeedsDisplay() } }

    /// Active guide lines in content coordinates.
    var verticalGuide: CGFloat? { didSet { setNeedsDisplay() } }
    var horizontalGuide: CGFloat? { didSet { setNeedsDisplay() } }

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .clear
        isUserInteractionEnabled = false
        contentMode = .redraw
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func draw(_ rect: CGRect) {
        guard let ctx = UIGraphicsGetCurrentContext() else { return }

        if showGrid {
            ctx.setStrokeColor(UIColor.white.withAlphaComponent(0.06).cgColor)
            ctx.setLineWidth(1)
            var x: CGFloat = 0
            while x <= bounds.width {
                ctx.move(to: CGPoint(x: x, y: 0))
                ctx.addLine(to: CGPoint(x: x, y: bounds.height))
                x += gridSpacing
            }
            var y: CGFloat = 0
            while y <= bounds.height {
                ctx.move(to: CGPoint(x: 0, y: y))
                ctx.addLine(to: CGPoint(x: bounds.width, y: y))
                y += gridSpacing
            }
            ctx.strokePath()
        }

        // Center crosshair (brighter), marking the canvas origin.
        ctx.setStrokeColor(MJSTheme.jade.withAlphaComponent(0.18).cgColor)
        ctx.setLineWidth(1.5)
        ctx.move(to: CGPoint(x: bounds.midX, y: 0))
        ctx.addLine(to: CGPoint(x: bounds.midX, y: bounds.height))
        ctx.move(to: CGPoint(x: 0, y: bounds.midY))
        ctx.addLine(to: CGPoint(x: bounds.width, y: bounds.midY))
        ctx.strokePath()

        // Alignment guides.
        ctx.setStrokeColor(MJSTheme.gold.withAlphaComponent(0.9).cgColor)
        ctx.setLineWidth(1)
        ctx.setLineDash(phase: 0, lengths: [4, 4])
        if let vx = verticalGuide {
            ctx.move(to: CGPoint(x: vx, y: 0))
            ctx.addLine(to: CGPoint(x: vx, y: bounds.height))
        }
        if let hy = horizontalGuide {
            ctx.move(to: CGPoint(x: 0, y: hy))
            ctx.addLine(to: CGPoint(x: bounds.width, y: hy))
        }
        ctx.strokePath()
        ctx.setLineDash(phase: 0, lengths: [])
    }
}
