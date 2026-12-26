import Foundation

/// Mode 4: Đèn LED Chạy Chữ (Scrolling dot-matrix marquee supporting full Vietnamese diacritics).
final class LEDMarqueeMode: ConsoleModeController {
    var keepScreenAwake: Bool { true }

    private let textKey = "pocketretro.ledText"
    private let presets: [String] = [
        "XIN CHÀO! POCKET RETRO ★",
        "CHÀO NGÀY MỚI VUI VẺ ♥",
        "I PHONE 6S • SPACE GRAY",
        "HÔM NAY LÀ MỘT NGÀY ĐẸP!",
        "BẤM NÚT A ĐỂ NHẬP CHỮ MỚI"
    ]

    private var presetIndex = 0
    private var message: String
    private var bannerWidth = 64
    private var bannerHeight = 26
    private var bannerBits: [UInt8] = []
    private var scrollX: Double = -64
    private var speedLevel = 3 // 1...5
    private var inverted = true
    private var paused = false
    private var animTime: TimeInterval = 0

    var onRequestTextInput: ((String) -> Void)?

    init() {
        let saved = UserDefaults.standard.string(forKey: textKey)
        message = (saved?.isEmpty == false) ? saved! : presets[0]
        rebuildBanner()
    }

    func setMessage(_ newText: String) {
        let trimmed = newText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        message = trimmed
        UserDefaults.standard.set(message, forKey: textKey)
        rebuildBanner()
        scrollX = -64
        ChiptuneAudio.shared.play(.select)
    }

    func currentMessage() -> String {
        message
    }

    private func rebuildBanner() {
        let raster = BitmapFont.rasterizeBanner(text: message, pixelHeight: 26)
        bannerWidth = raster.width
        bannerHeight = raster.height
        bannerBits = raster.bits
    }

    func update(dt: TimeInterval) {
        animTime += dt
        if !paused {
            let speedPxPerSec = Double(speedLevel) * 14.0 + 10.0
            scrollX += speedPxPerSec * dt
            if scrollX > Double(bannerWidth + 8) {
                scrollX = -64
            }
        }
    }

    func render(into fb: inout LCDFramebuffer) {
        fb.clear(0)

        // Running LED border marquee lights top & bottom
        let chase = Int(animTime * Double(speedLevel + 3)) % 4
        for x in 0..<64 {
            if (x + chase) % 4 == 0 {
                fb.setPixel(x: x, y: 1, value: 3)
                fb.setPixel(x: 63 - x, y: 46, value: 3)
            } else {
                fb.setPixel(x: x, y: 1, value: 1)
                fb.setPixel(x: 63 - x, y: 46, value: 1)
            }
        }

        // Top mini status strip
        fb.drawText("LED", x: 2, y: 4, value: 2, compact: true)
        fb.drawText("SPD:\(speedLevel)", x: 19, y: 4, value: 2, compact: true)
        fb.drawText(paused ? "STOP" : "RUN", x: 46, y: 4, value: 3, compact: true)

        // Banner matrix centered vertically between y=11 and y=37
        let startX = Int(round(scrollX))
        let offsetY = 11
        for by in 0..<bannerHeight {
            let rowStart = by * bannerWidth
            for bx in 0..<64 {
                let srcX = startX + bx
                if srcX >= 0 && srcX < bannerWidth {
                    let v = bannerBits[rowStart + srcX]
                    if v > 0 {
                        fb.setPixel(x: bx, y: offsetY + by, value: 3)
                    }
                }
            }
        }

        // Footer controls hint
        fb.drawCenteredText("A:NHAP <>:TOC", y: 39, value: 2, compact: true)

        if inverted {
            fb.invertAll()
        }
    }

    func handleButton(_ button: ConsoleButton) -> Bool {
        switch button {
        case .a:
            ChiptuneAudio.shared.play(.select)
            onRequestTextInput?(message)
            return true
        case .left:
            speedLevel = max(1, speedLevel - 1)
            ChiptuneAudio.shared.play(.click)
            return true
        case .right:
            speedLevel = min(5, speedLevel + 1)
            ChiptuneAudio.shared.play(.click)
            return true
        case .up:
            presetIndex = (presetIndex + 1) % presets.count
            setMessage(presets[presetIndex])
            return true
        case .down:
            presetIndex = (presetIndex + presets.count - 1) % presets.count
            setMessage(presets[presetIndex])
            return true
        case .select:
            inverted.toggle()
            ChiptuneAudio.shared.play(.lightToggle)
            return true
        default:
            return false
        }
    }
}
