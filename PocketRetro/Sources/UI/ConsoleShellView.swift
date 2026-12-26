import UIKit

/// Space Gray anodized aluminum background with procedural brushed grain, chamfered edge, screws, and speaker grille.
final class SpaceGrayChassisView: UIView {
    private var cachedGrain: UIImage?

    override init(frame: CGRect) {
        super.init(frame: frame)
        isOpaque = true
        contentMode = .redraw
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func buildGrainPattern() -> UIImage {
        let size = CGSize(width: 128, height: 128)
        let renderer = UIGraphicsImageRenderer(size: size)
        return renderer.image { ctx in
            let cg = ctx.cgContext
            var seed: UInt32 = 0x5EED_6061
            for y in 0..<128 {
                seed = seed &* 1664525 &+ 1013904223
                let alpha = CGFloat((seed >> 24) & 0x0F) / 420.0
                let bright = ((seed >> 16) & 1) == 0
                cg.setFillColor((bright ? UIColor.white : UIColor.black).withAlphaComponent(alpha).cgColor)
                cg.fill(CGRect(x: 0, y: y, width: 128, height: 1))
            }
        }
    }

    override func draw(_ rect: CGRect) {
        guard let ctx = UIGraphicsGetCurrentContext() else { return }
        let space = CGColorSpaceCreateDeviceRGB()

        // Base Space Gray anodized aluminum gradient
        let colors = [
            UIColor(red: 0.34, green: 0.35, blue: 0.38, alpha: 1).cgColor,
            UIColor(red: 0.27, green: 0.28, blue: 0.31, alpha: 1).cgColor,
            UIColor(red: 0.21, green: 0.22, blue: 0.24, alpha: 1).cgColor
        ] as CFArray
        if let grad = CGGradient(colorsSpace: space, colors: colors, locations: [0.0, 0.45, 1.0]) {
            ctx.drawLinearGradient(
                grad,
                start: CGPoint(x: 0, y: 0),
                end: CGPoint(x: bounds.width * 0.25, y: bounds.height),
                options: []
            )
        }

        // Subtle side metallic sheen
        let sheenColors = [
            UIColor.white.withAlphaComponent(0.08).cgColor,
            UIColor.clear.cgColor,
            UIColor.black.withAlphaComponent(0.14).cgColor
        ] as CFArray
        if let sheen = CGGradient(colorsSpace: space, colors: sheenColors, locations: [0.0, 0.5, 1.0]) {
            ctx.drawLinearGradient(
                sheen,
                start: CGPoint(x: 0, y: 0),
                end: CGPoint(x: bounds.width, y: 0),
                options: []
            )
        }

        // Brushed aluminum texture overlay
        if cachedGrain == nil {
            cachedGrain = buildGrainPattern()
        }
        if let patternImage = cachedGrain {
            let patternColor = UIColor(patternImage: patternImage)
            ctx.setFillColor(patternColor.cgColor)
            ctx.fill(bounds)
        }

        // Outer chamfered machined border
        let outerRect = bounds.insetBy(dx: 5, dy: 5)
        let outerPath = UIBezierPath(roundedRect: outerRect, cornerRadius: 22)
        ctx.setStrokeColor(UIColor.white.withAlphaComponent(0.16).cgColor)
        ctx.setLineWidth(1.5)
        ctx.addPath(outerPath.cgPath)
        ctx.strokePath()

        let innerPath = UIBezierPath(roundedRect: bounds.insetBy(dx: 6.5, dy: 6.5), cornerRadius: 20.5)
        ctx.setStrokeColor(UIColor.black.withAlphaComponent(0.28).cgColor)
        ctx.setLineWidth(1.0)
        ctx.addPath(innerPath.cgPath)
        ctx.strokePath()

        // 4 subtle machined corner screws
        let screwOffset: CGFloat = 18
        let screwPoints = [
            CGPoint(x: screwOffset, y: screwOffset + 6),
            CGPoint(x: bounds.width - screwOffset, y: screwOffset + 6),
            CGPoint(x: screwOffset, y: bounds.height - screwOffset - 4),
            CGPoint(x: bounds.width - screwOffset, y: bounds.height - screwOffset - 4)
        ]
        for pt in screwPoints {
            drawScrew(in: ctx, at: pt, radius: 4.5)
        }

        // Diagonal classic handheld speaker grille (bottom right)
        drawSpeakerGrille(in: ctx, origin: CGPoint(x: bounds.width - 88, y: bounds.height - 86))
    }

    private func drawScrew(in ctx: CGContext, at center: CGPoint, radius: CGFloat) {
        let r = CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2)
        ctx.setFillColor(UIColor(white: 0.16, alpha: 0.85).cgColor)
        ctx.fillEllipse(in: r.insetBy(dx: -0.8, dy: -0.8))

        ctx.setFillColor(UIColor(red: 0.42, green: 0.44, blue: 0.47, alpha: 1).cgColor)
        ctx.fillEllipse(in: r)

        ctx.setStrokeColor(UIColor(white: 0.18, alpha: 0.8).cgColor)
        ctx.setLineWidth(1.2)
        ctx.move(to: CGPoint(x: center.x - radius * 0.55, y: center.y - radius * 0.25))
        ctx.addLine(to: CGPoint(x: center.x + radius * 0.55, y: center.y + radius * 0.25))
        ctx.strokePath()
    }

    private func drawSpeakerGrille(in ctx: CGContext, origin: CGPoint) {
        ctx.saveGState()
        ctx.translateBy(x: origin.x, y: origin.y)
        ctx.rotate(by: -0.45)
        for i in 0..<6 {
            let slot = CGRect(x: CGFloat(i) * 11.0, y: 0, width: 4.5, height: 38)
            let path = UIBezierPath(roundedRect: slot, cornerRadius: 2.25)
            ctx.setFillColor(UIColor(white: 0.09, alpha: 0.88).cgColor)
            ctx.addPath(path.cgPath)
            ctx.fillPath()

            let rim = UIBezierPath(roundedRect: slot.offsetBy(dx: 0.6, dy: 0.8), cornerRadius: 2.25)
            ctx.setStrokeColor(UIColor.white.withAlphaComponent(0.10).cgColor)
            ctx.setLineWidth(0.8)
            ctx.addPath(rim.cgPath)
            ctx.strokePath()
        }
        ctx.restoreGState()
    }
}

/// Interactive sculpted D-Pad supporting press, drag-slide, and held directional feedback.
final class DPadControl: UIControl {
    var onDirection: ((ConsoleButton) -> Void)?
    private var activeDirection: ConsoleButton? {
        didSet { setNeedsDisplay() }
    }

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .clear
        isMultipleTouchEnabled = false
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func draw(_ rect: CGRect) {
        guard let ctx = UIGraphicsGetCurrentContext() else { return }
        let cx = bounds.midX
        let cy = bounds.midY
        let armW = bounds.width * 0.34
        let armL = bounds.width * 0.94

        // Circular recessed well
        let wellRect = bounds.insetBy(dx: 2, dy: 2)
        ctx.setFillColor(UIColor.black.withAlphaComponent(0.28).cgColor)
        ctx.fillEllipse(in: wellRect)
        ctx.setStrokeColor(UIColor.white.withAlphaComponent(0.09).cgColor)
        ctx.setLineWidth(1.2)
        ctx.strokeEllipse(in: wellRect)

        // Cross shadow
        let vRect = CGRect(x: cx - armW / 2, y: cy - armL / 2, width: armW, height: armL)
        let hRect = CGRect(x: cx - armL / 2, y: cy - armW / 2, width: armL, height: armW)

        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: 3), blur: 4, color: UIColor.black.withAlphaComponent(0.55).cgColor)
        let crossPath = UIBezierPath(roundedRect: vRect, cornerRadius: 7)
        crossPath.append(UIBezierPath(roundedRect: hRect, cornerRadius: 7))
        ctx.setFillColor(UIColor(red: 0.14, green: 0.15, blue: 0.17, alpha: 1).cgColor)
        ctx.addPath(crossPath.cgPath)
        ctx.fillPath()
        ctx.restoreGState()

        // Inner beveled top highlight
        ctx.setStrokeColor(UIColor.white.withAlphaComponent(0.11).cgColor)
        ctx.setLineWidth(1.0)
        ctx.addPath(UIBezierPath(roundedRect: vRect.insetBy(dx: 1.5, dy: 1.5), cornerRadius: 6).cgPath)
        ctx.addPath(UIBezierPath(roundedRect: hRect.insetBy(dx: 1.5, dy: 1.5), cornerRadius: 6).cgPath)
        ctx.strokePath()

        // Pressed direction glow
        if let dir = activeDirection {
            ctx.setFillColor(UIColor.white.withAlphaComponent(0.16).cgColor)
            let highlight: CGRect
            switch dir {
            case .up: highlight = CGRect(x: vRect.minX + 3, y: vRect.minY + 3, width: armW - 6, height: armL * 0.3)
            case .down: highlight = CGRect(x: vRect.minX + 3, y: vRect.maxY - armL * 0.3 - 3, width: armW - 6, height: armL * 0.3)
            case .left: highlight = CGRect(x: hRect.minX + 3, y: hRect.minY + 3, width: armL * 0.3, height: armW - 6)
            case .right: highlight = CGRect(x: hRect.maxX - armL * 0.3 - 3, y: hRect.minY + 3, width: armL * 0.3, height: armW - 6)
            default: highlight = .zero
            }
            let p = UIBezierPath(roundedRect: highlight, cornerRadius: 5)
            ctx.addPath(p.cgPath)
            ctx.fillPath()
        }

        // Direction arrow pips
        let pipColor = UIColor(white: 0.45, alpha: 0.75).cgColor
        drawTriangle(ctx, center: CGPoint(x: cx, y: vRect.minY + 12), dir: .up, color: pipColor)
        drawTriangle(ctx, center: CGPoint(x: cx, y: vRect.maxY - 12), dir: .down, color: pipColor)
        drawTriangle(ctx, center: CGPoint(x: hRect.minX + 12, y: cy), dir: .left, color: pipColor)
        drawTriangle(ctx, center: CGPoint(x: hRect.maxX - 12, y: cy), dir: .right, color: pipColor)

        // Center thumb dimple
        let dimple = CGRect(x: cx - armW * 0.32, y: cy - armW * 0.32, width: armW * 0.64, height: armW * 0.64)
        ctx.setFillColor(UIColor(white: 0.08, alpha: 0.65).cgColor)
        ctx.fillEllipse(in: dimple)
        ctx.setStrokeColor(UIColor.white.withAlphaComponent(0.08).cgColor)
        ctx.setLineWidth(1)
        ctx.strokeEllipse(in: dimple)
    }

    private func drawTriangle(_ ctx: CGContext, center: CGPoint, dir: ConsoleButton, color: CGColor) {
        let s: CGFloat = 5
        ctx.setFillColor(color)
        ctx.beginPath()
        switch dir {
        case .up:
            ctx.move(to: CGPoint(x: center.x, y: center.y - s))
            ctx.addLine(to: CGPoint(x: center.x - s, y: center.y + s * 0.7))
            ctx.addLine(to: CGPoint(x: center.x + s, y: center.y + s * 0.7))
        case .down:
            ctx.move(to: CGPoint(x: center.x, y: center.y + s))
            ctx.addLine(to: CGPoint(x: center.x - s, y: center.y - s * 0.7))
            ctx.addLine(to: CGPoint(x: center.x + s, y: center.y - s * 0.7))
        case .left:
            ctx.move(to: CGPoint(x: center.x - s, y: center.y))
            ctx.addLine(to: CGPoint(x: center.x + s * 0.7, y: center.y - s))
            ctx.addLine(to: CGPoint(x: center.x + s * 0.7, y: center.y + s))
        case .right:
            ctx.move(to: CGPoint(x: center.x + s, y: center.y))
            ctx.addLine(to: CGPoint(x: center.x - s * 0.7, y: center.y - s))
            ctx.addLine(to: CGPoint(x: center.x - s * 0.7, y: center.y + s))
        default:
            break
        }
        ctx.closePath()
        ctx.fillPath()
    }

    private func direction(for point: CGPoint) -> ConsoleButton? {
        let dx = point.x - bounds.midX
        let dy = point.y - bounds.midY
        if hypot(dx, dy) < bounds.width * 0.12 {
            return nil
        }
        if abs(dx) > abs(dy) {
            return dx > 0 ? .right : .left
        } else {
            return dy > 0 ? .down : .up
        }
    }

    override func beginTracking(_ touch: UITouch, with event: UIEvent?) -> Bool {
        let dir = direction(for: touch.location(in: self))
        activeDirection = dir
        if let dir = dir {
            Haptics.tap()
            onDirection?(dir)
        }
        return true
    }

    override func continueTracking(_ touch: UITouch, with event: UIEvent?) -> Bool {
        let dir = direction(for: touch.location(in: self))
        if dir != activeDirection {
            activeDirection = dir
            if let dir = dir {
                Haptics.tap()
                onDirection?(dir)
            }
        }
        return true
    }

    override func endTracking(_ touch: UITouch?, with event: UIEvent?) {
        activeDirection = nil
    }

    override func cancelTracking(with event: UIEvent?) {
        activeDirection = nil
    }
}

/// Tactile machined button with depth shadow and press bounce.
final class ConsoleActionButton: UIButton {
    var baseColor: UIColor = UIColor(red: 0.62, green: 0.14, blue: 0.28, alpha: 1) {
        didSet { updateStyle() }
    }

    override var isHighlighted: Bool {
        didSet {
            UIView.animate(withDuration: 0.06) {
                self.transform = self.isHighlighted ? CGAffineTransform(scaleX: 0.94, y: 0.94) : .identity
                self.layer.shadowOpacity = self.isHighlighted ? 0.18 : 0.48
                self.layer.shadowOffset = self.isHighlighted ? CGSize(width: 0, height: 1) : CGSize(width: 0, height: 4)
            }
        }
    }

    override init(frame: CGRect) {
        super.init(frame: frame)
        layer.borderWidth = 1.2
        layer.borderColor = UIColor.white.withAlphaComponent(0.18).cgColor
        layer.shadowColor = UIColor.black.cgColor
        layer.shadowOpacity = 0.48
        layer.shadowRadius = 3.5
        layer.shadowOffset = CGSize(width: 0, height: 4)
        titleLabel?.font = UIFont(name: "Menlo-Bold", size: 15) ?? UIFont.boldSystemFont(ofSize: 15)
        setTitleColor(UIColor(white: 0.94, alpha: 0.95), for: .normal)
        updateStyle()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        layer.cornerRadius = min(bounds.width, bounds.height) / 2
    }

    private func updateStyle() {
        backgroundColor = baseColor
    }
}
