//
//  MJSTileRenderer.swift
//  MahjongStudio
//
//  THE core of the app. Draws a mahjong tile entirely with CoreGraphics —
//  no image assets, fully vector, crisp at any zoom. Each tile is composed
//  of nine layers, drawn in order into a CGContext:
//
//    ① bottom thickness (3D base)
//    ② ceramic body
//    ③ rounded border
//    ④ double stroke
//    ⑤ inner shadow
//    ⑥ outer shadow (drawn behind the body)
//    ⑦ highlight reflection
//    ⑧ surface gradient
//    ⑨ subtle ambient light
//
//  Tile faces (numerals, 萬, winds, dragons) are produced as vector CGPaths
//  via CoreText glyph outlines; dots and bamboo are pure geometry.
//

import UIKit
import CoreText

enum MJSTileRenderer {

    // Suit ink colors.
    private static let inkGreen = UIColor(red: 0.10, green: 0.45, blue: 0.27, alpha: 1.0)
    private static let inkRed = UIColor(red: 0.78, green: 0.13, blue: 0.12, alpha: 1.0)
    private static let inkBlue = UIColor(red: 0.10, green: 0.28, blue: 0.55, alpha: 1.0)
    private static let inkDark = UIColor(red: 0.13, green: 0.15, blue: 0.18, alpha: 1.0)
    private static let dotBlue = UIColor(red: 0.12, green: 0.34, blue: 0.62, alpha: 1.0)
    private static let dotGreen = UIColor(red: 0.11, green: 0.47, blue: 0.30, alpha: 1.0)
    private static let dotRed = UIColor(red: 0.80, green: 0.16, blue: 0.14, alpha: 1.0)

    /// Total size (face + thickness) needed to draw a tile at scale 1.
    static var nodeSize: CGSize {
        CGSize(width: MJSTileMetrics.faceSize.width,
               height: MJSTileMetrics.faceSize.height + MJSTileMetrics.thickness)
    }

    // MARK: - Public entry

    /// Draws a full tile into `ctx`. `bounds` is the whole node area
    /// (face + thickness). `pressed`/`elevation` drive interactive shading.
    static func draw(_ type: MJSTileType,
                     in ctx: CGContext,
                     bounds: CGRect,
                     elevation: CGFloat = 0) {
        let thickness = MJSTileMetrics.thickness
        let faceRect = CGRect(x: bounds.minX,
                              y: bounds.minY,
                              width: bounds.width,
                              height: bounds.height - thickness)
        let radius = MJSTileMetrics.cornerRadius

        ctx.saveGState()

        // ⑥ Outer shadow — cast by the whole tile onto the canvas.
        drawOuterShadow(ctx: ctx, faceRect: faceRect, radius: radius, elevation: elevation)

        // ① Bottom thickness — the side wall under the face.
        drawThickness(ctx: ctx, faceRect: faceRect, thickness: thickness, radius: radius)

        // ② Ceramic body + ⑧ surface gradient.
        drawCeramicBody(ctx: ctx, faceRect: faceRect, radius: radius)

        // ⑤ Inner shadow along top/left edges of the face.
        drawInnerShadow(ctx: ctx, faceRect: faceRect, radius: radius)

        // ③④ Rounded border + double stroke.
        drawBorders(ctx: ctx, faceRect: faceRect, radius: radius)

        // The face artwork sits inside an inset content rect.
        let content = faceRect.insetBy(dx: faceRect.width * 0.12, dy: faceRect.height * 0.10)
        drawFace(type, ctx: ctx, content: content)

        // ⑦ Top-corner highlight reflection.
        drawHighlight(ctx: ctx, faceRect: faceRect, radius: radius)

        // ⑨ Subtle ambient light wash (stronger when elevated/floating).
        drawAmbient(ctx: ctx, faceRect: faceRect, radius: radius, elevation: elevation)

        ctx.restoreGState()
    }

    // MARK: - ⑥ Outer shadow

    private static func drawOuterShadow(ctx: CGContext, faceRect: CGRect, radius: CGFloat, elevation: CGFloat) {
        ctx.saveGState()
        let blur = 6 + elevation * 14
        let offsetY = 3 + elevation * 8
        let alpha = 0.35 + elevation * 0.25
        ctx.setShadow(offset: CGSize(width: 0, height: offsetY),
                      blur: blur,
                      color: UIColor.black.withAlphaComponent(alpha).cgColor)
        let path = UIBezierPath(roundedRect: faceRect, cornerRadius: radius)
        ctx.addPath(path.cgPath)
        ctx.setFillColor(UIColor.black.withAlphaComponent(0.001).cgColor)
        ctx.fillPath()
        ctx.restoreGState()
    }

    // MARK: - ① Bottom thickness

    private static func drawThickness(ctx: CGContext, faceRect: CGRect, thickness: CGFloat, radius: CGFloat) {
        ctx.saveGState()
        let sideRect = CGRect(x: faceRect.minX,
                              y: faceRect.minY + thickness,
                              width: faceRect.width,
                              height: faceRect.height)
        let path = UIBezierPath(roundedRect: sideRect, cornerRadius: radius)
        ctx.addPath(path.cgPath)
        ctx.clip()
        let colors = [
            UIColor(red: 0.86, green: 0.82, blue: 0.74, alpha: 1).cgColor,
            UIColor(red: 0.66, green: 0.61, blue: 0.52, alpha: 1).cgColor,
            UIColor(red: 0.52, green: 0.47, blue: 0.39, alpha: 1).cgColor,
        ]
        if let grad = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                                 colors: colors as CFArray, locations: [0, 0.5, 1]) {
            ctx.drawLinearGradient(grad,
                                   start: CGPoint(x: sideRect.minX, y: sideRect.minY),
                                   end: CGPoint(x: sideRect.minX, y: sideRect.maxY),
                                   options: [])
        }
        ctx.restoreGState()
    }

    // MARK: - ② Ceramic body + ⑧ surface gradient

    private static func drawCeramicBody(ctx: CGContext, faceRect: CGRect, radius: CGFloat) {
        ctx.saveGState()
        let path = UIBezierPath(roundedRect: faceRect, cornerRadius: radius)
        ctx.addPath(path.cgPath)
        ctx.clip()

        // Base ceramic gradient (warm ivory, subtly lit from top-left).
        let colors = [
            UIColor(red: 0.99, green: 0.98, blue: 0.95, alpha: 1).cgColor,
            UIColor(red: 0.96, green: 0.95, blue: 0.90, alpha: 1).cgColor,
            UIColor(red: 0.90, green: 0.88, blue: 0.82, alpha: 1).cgColor,
        ]
        if let grad = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                                 colors: colors as CFArray, locations: [0, 0.55, 1]) {
            ctx.drawLinearGradient(grad,
                                   start: CGPoint(x: faceRect.minX, y: faceRect.minY),
                                   end: CGPoint(x: faceRect.maxX, y: faceRect.maxY),
                                   options: [])
        }

        // Soft radial sheen near the top-left for a glossy ceramic look.
        let sheenCenter = CGPoint(x: faceRect.minX + faceRect.width * 0.32,
                                  y: faceRect.minY + faceRect.height * 0.26)
        let sheenColors = [
            UIColor.white.withAlphaComponent(0.55).cgColor,
            UIColor.white.withAlphaComponent(0.0).cgColor,
        ]
        if let sheen = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                                  colors: sheenColors as CFArray, locations: [0, 1]) {
            ctx.drawRadialGradient(sheen,
                                   startCenter: sheenCenter, startRadius: 0,
                                   endCenter: sheenCenter, endRadius: faceRect.width * 0.7,
                                   options: [])
        }
        ctx.restoreGState()
    }

    // MARK: - ⑤ Inner shadow

    private static func drawInnerShadow(ctx: CGContext, faceRect: CGRect, radius: CGFloat) {
        ctx.saveGState()
        let path = UIBezierPath(roundedRect: faceRect, cornerRadius: radius)
        ctx.addPath(path.cgPath)
        ctx.clip()

        // Inner shadow on bottom/right (recessed face edges).
        let inset = faceRect.insetBy(dx: -2, dy: -2)
        let shadowPath = UIBezierPath(roundedRect: inset, cornerRadius: radius)
        let cut = UIBezierPath(roundedRect: faceRect.insetBy(dx: 1.5, dy: 1.5), cornerRadius: radius - 1.5)
        shadowPath.append(cut.reversing())
        ctx.addPath(shadowPath.cgPath)
        ctx.setShadow(offset: CGSize(width: 0, height: -1.5),
                      blur: 3,
                      color: UIColor(red: 0.35, green: 0.32, blue: 0.27, alpha: 0.5).cgColor)
        ctx.setFillColor(UIColor(red: 0.35, green: 0.32, blue: 0.27, alpha: 0.5).cgColor)
        ctx.fillPath()
        ctx.restoreGState()
    }

    // MARK: - ③④ Borders (double stroke)

    private static func drawBorders(ctx: CGContext, faceRect: CGRect, radius: CGFloat) {
        ctx.saveGState()
        // Outer crisp edge.
        let outer = UIBezierPath(roundedRect: faceRect.insetBy(dx: 0.75, dy: 0.75), cornerRadius: radius - 0.75)
        ctx.addPath(outer.cgPath)
        ctx.setStrokeColor(UIColor(red: 0.72, green: 0.68, blue: 0.60, alpha: 0.9).cgColor)
        ctx.setLineWidth(1.5)
        ctx.strokePath()

        // Inner bright line for the double-stroke bevel.
        let inner = UIBezierPath(roundedRect: faceRect.insetBy(dx: 2.5, dy: 2.5), cornerRadius: radius - 2.5)
        ctx.addPath(inner.cgPath)
        ctx.setStrokeColor(UIColor.white.withAlphaComponent(0.65).cgColor)
        ctx.setLineWidth(1.0)
        ctx.strokePath()
        ctx.restoreGState()
    }

    // MARK: - ⑦ Highlight reflection

    private static func drawHighlight(ctx: CGContext, faceRect: CGRect, radius: CGFloat) {
        ctx.saveGState()
        let path = UIBezierPath(roundedRect: faceRect, cornerRadius: radius)
        ctx.addPath(path.cgPath)
        ctx.clip()
        // Diagonal glossy streak across the upper portion.
        let streak = UIBezierPath()
        streak.move(to: CGPoint(x: faceRect.minX, y: faceRect.minY))
        streak.addLine(to: CGPoint(x: faceRect.minX + faceRect.width * 0.55, y: faceRect.minY))
        streak.addLine(to: CGPoint(x: faceRect.minX, y: faceRect.minY + faceRect.height * 0.42))
        streak.close()
        ctx.addPath(streak.cgPath)
        ctx.clip()
        let colors = [
            UIColor.white.withAlphaComponent(0.45).cgColor,
            UIColor.white.withAlphaComponent(0.0).cgColor,
        ]
        if let grad = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                                 colors: colors as CFArray, locations: [0, 1]) {
            ctx.drawLinearGradient(grad,
                                   start: CGPoint(x: faceRect.minX, y: faceRect.minY),
                                   end: CGPoint(x: faceRect.minX + faceRect.width * 0.4,
                                                y: faceRect.minY + faceRect.height * 0.4),
                                   options: [])
        }
        ctx.restoreGState()
    }

    // MARK: - ⑨ Ambient light

    private static func drawAmbient(ctx: CGContext, faceRect: CGRect, radius: CGFloat, elevation: CGFloat) {
        guard elevation > 0.01 else { return }
        ctx.saveGState()
        let path = UIBezierPath(roundedRect: faceRect, cornerRadius: radius)
        ctx.addPath(path.cgPath)
        ctx.clip()
        ctx.setFillColor(UIColor.white.withAlphaComponent(0.10 * elevation).cgColor)
        ctx.fill(faceRect)
        ctx.restoreGState()
    }

    // MARK: - Face dispatch

    private static func drawFace(_ type: MJSTileType, ctx: CGContext, content: CGRect) {
        switch type.suit {
        case .characters: drawCharacterFace(type, ctx: ctx, content: content)
        case .dots:       drawDotsFace(type, ctx: ctx, content: content)
        case .bamboo:     drawBambooFace(type, ctx: ctx, content: content)
        case .wind:       drawGlyphFace(type.honorGlyph ?? "", color: inkBlue, ctx: ctx, content: content)
        case .dragon:     drawDragonFace(type, ctx: ctx, content: content)
        }
    }

    // MARK: Characters (numeral on top, 萬 below)

    private static func drawCharacterFace(_ type: MJSTileType, ctx: CGContext, content: CGRect) {
        let numeral = type.chineseNumeral ?? ""
        let topRect = CGRect(x: content.minX, y: content.minY,
                             width: content.width, height: content.height * 0.46)
        let bottomRect = CGRect(x: content.minX, y: content.midY - content.height * 0.02,
                                width: content.width, height: content.height * 0.52)
        drawGlyph(numeral, color: inkRed, ctx: ctx, rect: topRect, weight: .bold)
        drawGlyph(MJSTileType.wanGlyph, color: inkGreen, ctx: ctx, rect: bottomRect, weight: .bold)
    }

    // MARK: Single centered glyph (winds)

    private static func drawGlyphFace(_ glyph: String, color: UIColor, ctx: CGContext, content: CGRect) {
        drawGlyph(glyph, color: color, ctx: ctx, rect: content, weight: .bold)
    }

    // MARK: Dragons

    private static func drawDragonFace(_ type: MJSTileType, ctx: CGContext, content: CGRect) {
        switch type {
        case .dragonRed:
            drawGlyph("中", color: inkRed, ctx: ctx, rect: content, weight: .heavy)
        case .dragonGreen:
            drawGlyph("發", color: inkGreen, ctx: ctx, rect: content, weight: .heavy)
        case .dragonWhite:
            // White dragon: a hollow double-framed rectangle.
            ctx.saveGState()
            let outer = content.insetBy(dx: content.width * 0.10, dy: content.height * 0.06)
            ctx.setStrokeColor(inkBlue.cgColor)
            ctx.setLineWidth(max(2.0, content.width * 0.045))
            let p1 = UIBezierPath(roundedRect: outer, cornerRadius: 4)
            ctx.addPath(p1.cgPath); ctx.strokePath()
            let inner = outer.insetBy(dx: outer.width * 0.12, dy: outer.height * 0.10)
            ctx.setLineWidth(max(1.2, content.width * 0.025))
            let p2 = UIBezierPath(roundedRect: inner, cornerRadius: 3)
            ctx.addPath(p2.cgPath); ctx.strokePath()
            ctx.restoreGState()
        default:
            break
        }
    }

    // MARK: Dots (筒) — concentric ring discs in a grid

    private static func drawDotsFace(_ type: MJSTileType, ctx: CGContext, content: CGRect) {
        guard let n = type.rank else { return }
        let positions = dotLayout(n, in: content)
        let dotDiameter = min(content.width, content.height) * dotScale(n)
        for (i, p) in positions.enumerated() {
            let color = dotColor(index: i, count: n)
            drawDot(ctx: ctx, center: p, diameter: dotDiameter, color: color)
        }
    }

    private static func dotScale(_ n: Int) -> CGFloat {
        switch n {
        case 1: return 0.42
        case 2, 3: return 0.30
        default: return 0.26
        }
    }

    private static func dotColor(index: Int, count: Int) -> UIColor {
        // Traditional-ish coloring: mix of blue/green/red across the disc.
        if count == 1 { return dotBlue }
        switch index % 3 {
        case 0: return dotBlue
        case 1: return dotGreen
        default: return dotRed
        }
    }

    private static func drawDot(ctx: CGContext, center: CGPoint, diameter: CGFloat, color: UIColor) {
        let r = diameter / 2
        let rect = CGRect(x: center.x - r, y: center.y - r, width: diameter, height: diameter)
        ctx.saveGState()
        // Outer ring with a radial gradient for a beaded look.
        ctx.addEllipse(in: rect)
        ctx.clip()
        let colors = [color.cgColor,
                      color.withAlphaComponent(0.85).cgColor,
                      UIColor.white.cgColor]
        if let grad = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                                 colors: colors as CFArray, locations: [0, 0.62, 0.66]) {
            ctx.drawRadialGradient(grad,
                                   startCenter: center, startRadius: 0,
                                   endCenter: center, endRadius: r,
                                   options: [.drawsAfterEndLocation])
        }
        ctx.restoreGState()
        // Crisp outer + inner ring outline.
        ctx.saveGState()
        ctx.setStrokeColor(color.cgColor)
        ctx.setLineWidth(max(1.0, diameter * 0.10))
        ctx.strokeEllipse(in: rect.insetBy(dx: diameter * 0.06, dy: diameter * 0.06))
        ctx.setFillColor(color.cgColor)
        let innerR = r * 0.34
        ctx.fillEllipse(in: CGRect(x: center.x - innerR, y: center.y - innerR,
                                   width: innerR * 2, height: innerR * 2))
        ctx.restoreGState()
    }

    /// Returns dot centers for n=1...9 inside `rect`.
    private static func dotLayout(_ n: Int, in rect: CGRect) -> [CGPoint] {
        func grid(cols: Int, rows: Int, indices: [(Int, Int)]) -> [CGPoint] {
            let cellW = rect.width / CGFloat(cols + 1)
            let cellH = rect.height / CGFloat(rows + 1)
            return indices.map { (c, r) in
                CGPoint(x: rect.minX + cellW * CGFloat(c + 1),
                        y: rect.minY + cellH * CGFloat(r + 1))
            }
        }
        switch n {
        case 1:
            return [CGPoint(x: rect.midX, y: rect.midY)]
        case 2:
            return grid(cols: 1, rows: 2, indices: [(0, 0), (0, 1)])
        case 3:
            return [CGPoint(x: rect.minX + rect.width * 0.22, y: rect.minY + rect.height * 0.22),
                    CGPoint(x: rect.midX, y: rect.midY),
                    CGPoint(x: rect.maxX - rect.width * 0.22, y: rect.maxY - rect.height * 0.22)]
        case 4:
            return grid(cols: 2, rows: 2, indices: [(0, 0), (1, 0), (0, 1), (1, 1)])
        case 5:
            return grid(cols: 2, rows: 2, indices: [(0, 0), (1, 0), (0, 1), (1, 1)])
                + [CGPoint(x: rect.midX, y: rect.midY)]
        case 6:
            return grid(cols: 2, rows: 3, indices: [(0,0),(1,0),(0,1),(1,1),(0,2),(1,2)])
        case 7:
            // top row of 3 slanted + 2x2 below
            let top = [CGPoint(x: rect.minX + rect.width*0.2, y: rect.minY + rect.height*0.16),
                       CGPoint(x: rect.midX, y: rect.minY + rect.height*0.24),
                       CGPoint(x: rect.maxX - rect.width*0.2, y: rect.minY + rect.height*0.32)]
            let bottom = grid(cols: 2, rows: 3, indices: [(0,1),(1,1),(0,2),(1,2)])
            return top + bottom
        case 8:
            return grid(cols: 2, rows: 4, indices: [(0,0),(1,0),(0,1),(1,1),(0,2),(1,2),(0,3),(1,3)])
        case 9:
            return grid(cols: 3, rows: 3, indices: (0..<3).flatMap { r in (0..<3).map { ($0, r) } })
        default:
            return []
        }
    }

    // MARK: Bamboo (條) — vertical stalks; 1 bamboo = a bird

    private static func drawBambooFace(_ type: MJSTileType, ctx: CGContext, content: CGRect) {
        guard let n = type.rank else { return }
        if n == 1 {
            drawBird(ctx: ctx, rect: content)
            return
        }
        let positions = bambooLayout(n, in: content)
        let stalkW = min(content.width, content.height) * 0.085
        let stalkH = content.height * (n <= 3 ? 0.26 : 0.22)
        for p in positions {
            let color = bambooColor(for: p, in: content, count: n)
            drawBambooStalk(ctx: ctx, center: p, width: stalkW, height: stalkH, color: color)
        }
    }

    private static func bambooColor(for p: CGPoint, in rect: CGRect, count: Int) -> UIColor {
        // Mostly green with red accents on certain counts (traditional feel).
        if count == 8 { return inkGreen }
        let t = (p.x - rect.minX) / rect.width
        return t > 0.66 && count >= 4 ? inkRed : inkGreen
    }

    private static func drawBambooStalk(ctx: CGContext, center: CGPoint, width: CGFloat, height: CGFloat, color: UIColor) {
        ctx.saveGState()
        let rect = CGRect(x: center.x - width/2, y: center.y - height/2, width: width, height: height)
        // Stalk body with rounded ends + center node band.
        let body = UIBezierPath(roundedRect: rect, cornerRadius: width/2)
        ctx.addPath(body.cgPath)
        ctx.clip()
        let colors = [color.withAlphaComponent(0.95).cgColor,
                      color.cgColor,
                      UIColor.black.withAlphaComponent(0.25).cgColor]
        if let grad = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                                 colors: colors as CFArray, locations: [0, 0.5, 1]) {
            ctx.drawLinearGradient(grad,
                                   start: CGPoint(x: rect.minX, y: rect.minY),
                                   end: CGPoint(x: rect.maxX, y: rect.maxY), options: [])
        }
        ctx.restoreGState()
        // Node band.
        ctx.saveGState()
        ctx.setStrokeColor(UIColor.white.withAlphaComponent(0.7).cgColor)
        ctx.setLineWidth(max(1, width * 0.18))
        ctx.move(to: CGPoint(x: rect.minX, y: rect.midY))
        ctx.addLine(to: CGPoint(x: rect.maxX, y: rect.midY))
        ctx.strokePath()
        // End caps.
        ctx.setFillColor(color.cgColor)
        ctx.fillEllipse(in: CGRect(x: center.x - width*0.6, y: rect.minY - width*0.15,
                                   width: width*1.2, height: width*0.6))
        ctx.fillEllipse(in: CGRect(x: center.x - width*0.6, y: rect.maxY - width*0.45,
                                   width: width*1.2, height: width*0.6))
        ctx.restoreGState()
    }

    private static func bambooLayout(_ n: Int, in rect: CGRect) -> [CGPoint] {
        func grid(cols: Int, rows: Int, indices: [(Int, Int)]) -> [CGPoint] {
            let cellW = rect.width / CGFloat(cols + 1)
            let cellH = rect.height / CGFloat(rows + 1)
            return indices.map { (c, r) in
                CGPoint(x: rect.minX + cellW * CGFloat(c + 1),
                        y: rect.minY + cellH * CGFloat(r + 1))
            }
        }
        switch n {
        case 2: return grid(cols: 1, rows: 2, indices: [(0,0),(0,1)])
        case 3: return grid(cols: 3, rows: 1, indices: [(0,0),(1,0),(2,0)])
        case 4: return grid(cols: 2, rows: 2, indices: [(0,0),(1,0),(0,1),(1,1)])
        case 5: return grid(cols: 2, rows: 2, indices: [(0,0),(1,0),(0,1),(1,1)])
            + [CGPoint(x: rect.midX, y: rect.midY)]
        case 6: return grid(cols: 3, rows: 2, indices: [(0,0),(1,0),(2,0),(0,1),(1,1),(2,1)])
        case 7:
            return [CGPoint(x: rect.midX, y: rect.minY + rect.height*0.16)]
                + grid(cols: 3, rows: 3, indices: [(0,1),(1,1),(2,1),(0,2),(1,2),(2,2)])
        case 8: return grid(cols: 4, rows: 2, indices: [(0,0),(1,0),(2,0),(3,0),(0,1),(1,1),(2,1),(3,1)])
        case 9: return grid(cols: 3, rows: 3, indices: (0..<3).flatMap { r in (0..<3).map { ($0, r) } })
        default: return []
        }
    }

    /// 1-bamboo is traditionally a bird; draw a stylized vector sparrow.
    private static func drawBird(ctx: CGContext, rect: CGRect) {
        ctx.saveGState()
        let cx = rect.midX
        let cy = rect.midY
        let s = min(rect.width, rect.height)

        // Body (teardrop).
        let body = UIBezierPath()
        body.move(to: CGPoint(x: cx, y: cy - s*0.30))
        body.addCurve(to: CGPoint(x: cx + s*0.20, y: cy + s*0.10),
                      controlPoint1: CGPoint(x: cx + s*0.22, y: cy - s*0.20),
                      controlPoint2: CGPoint(x: cx + s*0.24, y: cy - s*0.02))
        body.addCurve(to: CGPoint(x: cx, y: cy + s*0.30),
                      controlPoint1: CGPoint(x: cx + s*0.14, y: cy + s*0.24),
                      controlPoint2: CGPoint(x: cx + s*0.06, y: cy + s*0.30))
        body.addCurve(to: CGPoint(x: cx - s*0.20, y: cy + s*0.10),
                      controlPoint1: CGPoint(x: cx - s*0.06, y: cy + s*0.30),
                      controlPoint2: CGPoint(x: cx - s*0.14, y: cy + s*0.24))
        body.addCurve(to: CGPoint(x: cx, y: cy - s*0.30),
                      controlPoint1: CGPoint(x: cx - s*0.24, y: cy - s*0.02),
                      controlPoint2: CGPoint(x: cx - s*0.22, y: cy - s*0.20))
        body.close()
        ctx.addPath(body.cgPath)
        ctx.setFillColor(inkGreen.cgColor)
        ctx.fillPath()

        // Wings (two red strokes fanning out).
        ctx.setStrokeColor(inkRed.cgColor)
        ctx.setLineWidth(max(2, s*0.05))
        ctx.setLineCap(.round)
        for sign in [CGFloat(-1), 1] {
            ctx.move(to: CGPoint(x: cx, y: cy - s*0.05))
            ctx.addQuadCurve(to: CGPoint(x: cx + sign*s*0.30, y: cy - s*0.02),
                             control: CGPoint(x: cx + sign*s*0.18, y: cy - s*0.22))
        }
        ctx.strokePath()

        // Head + beak.
        ctx.setFillColor(inkGreen.cgColor)
        ctx.fillEllipse(in: CGRect(x: cx - s*0.09, y: cy - s*0.42, width: s*0.18, height: s*0.18))
        let beak = UIBezierPath()
        beak.move(to: CGPoint(x: cx, y: cy - s*0.44))
        beak.addLine(to: CGPoint(x: cx + s*0.12, y: cy - s*0.50))
        beak.addLine(to: CGPoint(x: cx + s*0.01, y: cy - s*0.34))
        beak.close()
        ctx.addPath(beak.cgPath)
        ctx.setFillColor(inkRed.cgColor)
        ctx.fillPath()

        // Tail feathers.
        ctx.setStrokeColor(inkGreen.cgColor)
        ctx.setLineWidth(max(1.5, s*0.04))
        for sign in [CGFloat(-1), 0, 1] {
            ctx.move(to: CGPoint(x: cx, y: cy + s*0.28))
            ctx.addLine(to: CGPoint(x: cx + sign*s*0.12, y: cy + s*0.46))
        }
        ctx.strokePath()
        ctx.restoreGState()
    }

    // MARK: - Vector glyph drawing via CoreText

    /// Renders `glyph` centered in `rect` as a filled vector path (crisp at
    /// any zoom because it uses glyph outlines, not rasterized text).
    private static func drawGlyph(_ glyph: String,
                                  color: UIColor,
                                  ctx: CGContext,
                                  rect: CGRect,
                                  weight: UIFont.Weight) {
        guard !glyph.isEmpty else { return }
        // Pick a point size that fills the rect, then scale the outline to fit.
        let probeSize: CGFloat = 100

        // Use a CTLine so CoreText performs automatic font substitution. The
        // system font (San Francisco) has no CJK ideographs, so 萬/東/中/發…
        // get swapped to a font that does (e.g. PingFang). Building glyph paths
        // straight from UIFont.systemFont would yield empty glyphs → blank face.
        let baseFont = UIFont.systemFont(ofSize: probeSize, weight: weight)
        let attributed = NSAttributedString(string: glyph, attributes: [.font: baseFont])
        let line = CTLineCreateWithAttributedString(attributed)
        guard let runs = CTLineGetGlyphRuns(line) as? [CTRun] else { return }

        let combined = CGMutablePath()
        for run in runs {
            let attrs = CTRunGetAttributes(run) as NSDictionary
            guard let runFontRaw = attrs[kCTFontAttributeName as String] else { continue }
            let runFont = runFontRaw as! CTFont

            let count = CTRunGetGlyphCount(run)
            guard count > 0 else { continue }
            var glyphs = [CGGlyph](repeating: 0, count: count)
            var positions = [CGPoint](repeating: .zero, count: count)
            CTRunGetGlyphs(run, CFRangeMake(0, count), &glyphs)
            CTRunGetPositions(run, CFRangeMake(0, count), &positions)

            for i in 0..<count {
                guard let p = CTFontCreatePathForGlyph(runFont, glyphs[i], nil) else { continue }
                let t = CGAffineTransform(translationX: positions[i].x, y: positions[i].y)
                combined.addPath(p, transform: t)
            }
        }

        let box = combined.boundingBoxOfPath
        guard box.width > 0, box.height > 0 else { return }

        let scale = min(rect.width / box.width, rect.height / box.height) * 0.92
        ctx.saveGState()
        // CoreText paths are y-up; flip into the y-down CG context.
        ctx.translateBy(x: rect.midX, y: rect.midY)
        ctx.scaleBy(x: scale, y: -scale)
        ctx.translateBy(x: -box.midX, y: -box.midY)

        // Subtle ink shadow for depth.
        ctx.setShadow(offset: CGSize(width: 0, height: -0.6/scale),
                      blur: 1.2/scale,
                      color: UIColor.black.withAlphaComponent(0.18).cgColor)
        ctx.addPath(combined)
        ctx.setFillColor(color.cgColor)
        ctx.fillPath()
        ctx.restoreGState()
    }
}
