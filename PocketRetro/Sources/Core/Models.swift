import UIKit

enum ConsoleMode: Int, CaseIterable {
    case menu = -1
    case pet = 0
    case snake = 1
    case clock = 2
    case led = 3

    static let selectableModes: [ConsoleMode] = [.pet, .snake, .clock, .led]

    var shortName: String {
        switch self {
        case .menu: return "MENU"
        case .pet: return "THU AO"
        case .snake: return "RAN"
        case .clock: return "GIO"
        case .led: return "LED"
        }
    }

    var displayTitle: String {
        switch self {
        case .menu: return "CHON CHE DO"
        case .pet: return "1.THU AO"
        case .snake: return "2.RAN SAN"
        case .clock: return "3.DONG HO"
        case .led: return "4.DEN LED"
        }
    }
}

enum ConsoleButton {
    case up
    case down
    case left
    case right
    case a
    case b
    case select
    case mode
    case light
    case sound
}

struct LCDTheme {
    let id: String
    let name: String
    let backgroundTop: UIColor
    let backgroundBottom: UIColor
    let pixelOff: UIColor
    let pixelShade1: UIColor
    let pixelShade2: UIColor
    let pixelOn: UIColor
    let glowColor: UIColor
    let ledActive: Bool

    static let all: [LCDTheme] = [
        LCDTheme(
            id: "olive",
            name: "DMG",
            backgroundTop: UIColor(red: 0.62, green: 0.70, blue: 0.31, alpha: 1),
            backgroundBottom: UIColor(red: 0.51, green: 0.59, blue: 0.25, alpha: 1),
            pixelOff: UIColor(red: 0.48, green: 0.56, blue: 0.23, alpha: 0.42),
            pixelShade1: UIColor(red: 0.32, green: 0.39, blue: 0.16, alpha: 0.55),
            pixelShade2: UIColor(red: 0.20, green: 0.27, blue: 0.11, alpha: 0.82),
            pixelOn: UIColor(red: 0.09, green: 0.14, blue: 0.07, alpha: 0.96),
            glowColor: UIColor(red: 0.78, green: 0.90, blue: 0.38, alpha: 0.38),
            ledActive: true
        ),
        LCDTheme(
            id: "amber",
            name: "AMB",
            backgroundTop: UIColor(red: 0.91, green: 0.68, blue: 0.28, alpha: 1),
            backgroundBottom: UIColor(red: 0.78, green: 0.52, blue: 0.17, alpha: 1),
            pixelOff: UIColor(red: 0.64, green: 0.40, blue: 0.12, alpha: 0.28),
            pixelShade1: UIColor(red: 0.44, green: 0.24, blue: 0.06, alpha: 0.52),
            pixelShade2: UIColor(red: 0.27, green: 0.14, blue: 0.03, alpha: 0.82),
            pixelOn: UIColor(red: 0.14, green: 0.07, blue: 0.02, alpha: 0.96),
            glowColor: UIColor(red: 1.0, green: 0.76, blue: 0.30, alpha: 0.40),
            ledActive: true
        ),
        LCDTheme(
            id: "ice",
            name: "ICE",
            backgroundTop: UIColor(red: 0.56, green: 0.77, blue: 0.80, alpha: 1),
            backgroundBottom: UIColor(red: 0.43, green: 0.63, blue: 0.68, alpha: 1),
            pixelOff: UIColor(red: 0.35, green: 0.54, blue: 0.59, alpha: 0.34),
            pixelShade1: UIColor(red: 0.20, green: 0.35, blue: 0.40, alpha: 0.55),
            pixelShade2: UIColor(red: 0.11, green: 0.22, blue: 0.27, alpha: 0.82),
            pixelOn: UIColor(red: 0.05, green: 0.11, blue: 0.15, alpha: 0.96),
            glowColor: UIColor(red: 0.62, green: 0.92, blue: 0.98, alpha: 0.40),
            ledActive: true
        ),
        LCDTheme(
            id: "off",
            name: "OFF",
            backgroundTop: UIColor(red: 0.58, green: 0.61, blue: 0.55, alpha: 1),
            backgroundBottom: UIColor(red: 0.48, green: 0.51, blue: 0.45, alpha: 1),
            pixelOff: UIColor(red: 0.42, green: 0.45, blue: 0.39, alpha: 0.22),
            pixelShade1: UIColor(red: 0.30, green: 0.32, blue: 0.28, alpha: 0.42),
            pixelShade2: UIColor(red: 0.20, green: 0.22, blue: 0.19, alpha: 0.72),
            pixelOn: UIColor(red: 0.11, green: 0.13, blue: 0.11, alpha: 0.90),
            glowColor: UIColor.clear,
            ledActive: false
        )
    ]
}

/// 64x48 4-shade dot-matrix framebuffer
struct LCDFramebuffer {
    static let width = 64
    static let height = 48
    var pixels: [UInt8] // 0 = off, 1 = faint, 2 = medium, 3 = dark

    init() {
        pixels = [UInt8](repeating: 0, count: Self.width * Self.height)
    }

    mutating func clear(_ value: UInt8 = 0) {
        for i in 0..<pixels.count {
            pixels[i] = value
        }
    }

    @inline(__always)
    mutating func setPixel(x: Int, y: Int, value: UInt8 = 3) {
        guard x >= 0, x < Self.width, y >= 0, y < Self.height else { return }
        pixels[y * Self.width + x] = min(3, value)
    }

    @inline(__always)
    func getPixel(x: Int, y: Int) -> UInt8 {
        guard x >= 0, x < Self.width, y >= 0, y < Self.height else { return 0 }
        return pixels[y * Self.width + x]
    }

    mutating func fillRect(x: Int, y: Int, w: Int, h: Int, value: UInt8 = 3) {
        guard w > 0, h > 0 else { return }
        for py in y..<(y + h) {
            for px in x..<(x + w) {
                setPixel(x: px, y: py, value: value)
            }
        }
    }

    mutating func strokeRect(x: Int, y: Int, w: Int, h: Int, value: UInt8 = 3) {
        guard w > 0, h > 0 else { return }
        for px in x..<(x + w) {
            setPixel(x: px, y: y, value: value)
            setPixel(x: px, y: y + h - 1, value: value)
        }
        for py in y..<(y + h) {
            setPixel(x: x, y: py, value: value)
            setPixel(x: x + w - 1, y: py, value: value)
        }
    }

    mutating func drawHLine(x: Int, y: Int, length: Int, value: UInt8 = 3) {
        for i in 0..<length {
            setPixel(x: x + i, y: y, value: value)
        }
    }

    mutating func drawVLine(x: Int, y: Int, length: Int, value: UInt8 = 3) {
        for i in 0..<length {
            setPixel(x: x, y: y + i, value: value)
        }
    }

    mutating func drawBitmap(x: Int, y: Int, rows: [String], value: UInt8 = 3) {
        for (ry, row) in rows.enumerated() {
            for (rx, ch) in row.enumerated() {
                if ch == "#" || ch == "X" || ch == "1" {
                    setPixel(x: x + rx, y: y + ry, value: value)
                } else if ch == "+" || ch == "2" {
                    setPixel(x: x + rx, y: y + ry, value: min(2, value))
                } else if ch == "." || ch == ":" {
                    setPixel(x: x + rx, y: y + ry, value: 1)
                }
            }
        }
    }

    mutating func drawProgressBar(x: Int, y: Int, w: Int, h: Int, ratio: CGFloat) {
        strokeRect(x: x, y: y, w: w, h: h, value: 3)
        let innerW = max(0, w - 2)
        let filled = Int(round(max(0, min(1, ratio)) * CGFloat(innerW)))
        if filled > 0 {
            fillRect(x: x + 1, y: y + 1, w: filled, h: max(1, h - 2), value: 3)
        }
    }

    mutating func drawText(_ text: String, x: Int, y: Int, value: UInt8 = 3, compact: Bool = false) {
        BitmapFont.draw(text, into: &self, x: x, y: y, value: value, compact: compact)
    }

    mutating func drawCenteredText(_ text: String, y: Int, value: UInt8 = 3, compact: Bool = false) {
        let w = BitmapFont.measureWidth(text, compact: compact)
        let x = (Self.width - w) / 2
        drawText(text, x: x, y: y, value: value, compact: compact)
    }

    mutating func invertAll() {
        for i in 0..<pixels.count {
            pixels[i] = 3 - pixels[i]
        }
    }
}

protocol ConsoleModeController: AnyObject {
    var keepScreenAwake: Bool { get }
    func onEnter()
    func onExit()
    func update(dt: TimeInterval)
    func render(into fb: inout LCDFramebuffer)
    func handleButton(_ button: ConsoleButton) -> Bool
}

extension ConsoleModeController {
    var keepScreenAwake: Bool { false }
    func onEnter() {}
    func onExit() {}
}
