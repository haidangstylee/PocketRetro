import UIKit

/// Renders a 64x48 dot-matrix LCD with authentic pixel spacing, backlight glow, and subtle LCD ghosting.
final class LCDMatrixView: UIView {
    private var displayedPixels = [Float](repeating: 0, count: LCDFramebuffer.width * LCDFramebuffer.height)
    private var targetPixels = [UInt8](repeating: 0, count: LCDFramebuffer.width * LCDFramebuffer.height)

    var theme: LCDTheme = LCDTheme.all[0] {
        didSet { setNeedsDisplay() }
    }

    override init(frame: CGRect) {
        super.init(frame: frame)
        isOpaque = true
        contentMode = .redraw
        layer.cornerRadius = 5
        layer.masksToBounds = true
        layer.borderWidth = 1.5
        layer.borderColor = UIColor(white: 0.08, alpha: 0.75).cgColor
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func present(_ framebuffer: LCDFramebuffer, instant: Bool = false) {
        var changed = false
        for i in 0..<targetPixels.count {
            let v = framebuffer.pixels[i]
            if targetPixels[i] != v {
                targetPixels[i] = v
                changed = true
            }
            if instant {
                displayedPixels[i] = Float(v)
            } else {
                // Classic STN LCD slight persistence for organic retro look
                let target = Float(v)
                let current = displayedPixels[i]
                let rate: Float = target > current ? 0.62 : 0.42
                let next = current + (target - current) * rate
                if abs(next - target) < 0.08 {
                    displayedPixels[i] = target
                } else {
                    displayedPixels[i] = next
                    changed = true
                }
            }
        }
        if changed || instant {
            setNeedsDisplay()
        }
    }

    override func draw(_ rect: CGRect) {
        guard let ctx = UIGraphicsGetCurrentContext() else { return }

        // 1. Backlight gradient
        let colors = [theme.backgroundTop.cgColor, theme.backgroundBottom.cgColor] as CFArray
        let space = CGColorSpaceCreateDeviceRGB()
        if let grad = CGGradient(colorsSpace: space, colors: colors, locations: [0.0, 1.0]) {
            ctx.drawLinearGradient(
                grad,
                start: CGPoint(x: 0, y: 0),
                end: CGPoint(x: 0, y: bounds.height),
                options: []
            )
        }

        // 2. Soft backlight radial glow when backlight is enabled
        if theme.ledActive {
            let glowColors = [
                theme.glowColor.cgColor,
                theme.glowColor.withAlphaComponent(0).cgColor
            ] as CFArray
            if let radial = CGGradient(colorsSpace: space, colors: glowColors, locations: [0.0, 1.0]) {
                let center = CGPoint(x: bounds.midX, y: bounds.midY * 0.92)
                ctx.drawRadialGradient(
                    radial,
                    startCenter: center,
                    startRadius: 8,
                    endCenter: center,
                    endRadius: max(bounds.width, bounds.height) * 0.72,
                    options: []
                )
            }
        }

        // 3. Dot-matrix grid geometry
        let cols = LCDFramebuffer.width
        let rows = LCDFramebuffer.height
        let padX: CGFloat = 5
        let padY: CGFloat = 5
        let drawW = max(1, bounds.width - padX * 2)
        let drawH = max(1, bounds.height - padY * 2)
        let cellW = drawW / CGFloat(cols)
        let cellH = drawH / CGFloat(rows)
        let gapX = max(0.55, cellW * 0.16)
        let gapY = max(0.55, cellH * 0.16)
        let dotW = max(1.0, cellW - gapX)
        let dotH = max(1.0, cellH - gapY)

        // Subtle drop shadow inside glass like a real recessed LCD layer
        let shadowOffsetX: CGFloat = 0.65
        let shadowOffsetY: CGFloat = 0.85

        // Extract RGB once for ultra-fast drawing
        let offColor = theme.pixelOff.cgColor
        let s1Color = theme.pixelShade1.cgColor
        let s2Color = theme.pixelShade2.cgColor
        let onColor = theme.pixelOn.cgColor

        // Batch off-pixels first
        ctx.setFillColor(offColor)
        for y in 0..<rows {
            let py = padY + CGFloat(y) * cellH + gapY * 0.5
            let rowStart = y * cols
            for x in 0..<cols {
                if displayedPixels[rowStart + x] < 0.25 {
                    let px = padX + CGFloat(x) * cellW + gapX * 0.5
                    ctx.fill(CGRect(x: px, y: py, width: dotW, height: dotH))
                }
            }
        }

        // LCD internal glass shadow for lit pixels
        ctx.setFillColor(UIColor(white: 0, alpha: 0.13).cgColor)
        for y in 0..<rows {
            let py = padY + CGFloat(y) * cellH + gapY * 0.5 + shadowOffsetY
            let rowStart = y * cols
            for x in 0..<cols {
                if displayedPixels[rowStart + x] >= 0.75 {
                    let px = padX + CGFloat(x) * cellW + gapX * 0.5 + shadowOffsetX
                    ctx.fill(CGRect(x: px, y: py, width: dotW, height: dotH))
                }
            }
        }

        // Shade 1
        ctx.setFillColor(s1Color)
        for y in 0..<rows {
            let py = padY + CGFloat(y) * cellH + gapY * 0.5
            let rowStart = y * cols
            for x in 0..<cols {
                let v = displayedPixels[rowStart + x]
                if v >= 0.25 && v < 1.35 {
                    let px = padX + CGFloat(x) * cellW + gapX * 0.5
                    ctx.fill(CGRect(x: px, y: py, width: dotW, height: dotH))
                }
            }
        }

        // Shade 2
        ctx.setFillColor(s2Color)
        for y in 0..<rows {
            let py = padY + CGFloat(y) * cellH + gapY * 0.5
            let rowStart = y * cols
            for x in 0..<cols {
                let v = displayedPixels[rowStart + x]
                if v >= 1.35 && v < 2.35 {
                    let px = padX + CGFloat(x) * cellW + gapX * 0.5
                    ctx.fill(CGRect(x: px, y: py, width: dotW, height: dotH))
                }
            }
        }

        // Shade 3 (Solid dark LCD segment)
        ctx.setFillColor(onColor)
        for y in 0..<rows {
            let py = padY + CGFloat(y) * cellH + gapY * 0.5
            let rowStart = y * cols
            for x in 0..<cols {
                if displayedPixels[rowStart + x] >= 2.35 {
                    let px = padX + CGFloat(x) * cellW + gapX * 0.5
                    ctx.fill(CGRect(x: px, y: py, width: dotW, height: dotH))
                }
            }
        }

        // 4. Subtle glass inner vignette & diagonal sheen
        let sheenColors = [
            UIColor.white.withAlphaComponent(0.11).cgColor,
            UIColor.white.withAlphaComponent(0.0).cgColor
        ] as CFArray
        if let sheen = CGGradient(colorsSpace: space, colors: sheenColors, locations: [0.0, 0.55]) {
            ctx.drawLinearGradient(
                sheen,
                start: CGPoint(x: 0, y: 0),
                end: CGPoint(x: bounds.width * 0.7, y: bounds.height * 0.6),
                options: []
            )
        }

        ctx.setStrokeColor(UIColor.black.withAlphaComponent(0.28).cgColor)
        ctx.setLineWidth(4)
        ctx.stroke(bounds)
    }
}
