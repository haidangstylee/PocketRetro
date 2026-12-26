import Foundation
import CoreGraphics

/// Mode 3: Đồng Hồ Để Bàn (Retro Desk Clock with giant dot-matrix digits, date, 12/24h, hourly chime).
final class DeskClockMode: ConsoleModeController {
    var keepScreenAwake: Bool { true }

    private var use24Hour = true
    private var chimeEnabled = true
    private var inverted = false
    private var lastChimeHour = -1
    private var animTime: TimeInterval = 0

    private let bellIcon = [
        "  #  ",
        " ### ",
        " ### ",
        "#####",
        "  #  "
    ]

    init() {
        if let v = UserDefaults.standard.object(forKey: "pocketretro.clock24h") as? Bool {
            use24Hour = v
        }
        if let c = UserDefaults.standard.object(forKey: "pocketretro.clockChime") as? Bool {
            chimeEnabled = c
        }
    }

    func update(dt: TimeInterval) {
        animTime += dt
        if chimeEnabled {
            let comps = Calendar.current.dateComponents([.hour, .minute, .second], from: Date())
            if let h = comps.hour, let m = comps.minute, let s = comps.second, m == 0 && s == 0 && h != lastChimeHour {
                lastChimeHour = h
                ChiptuneAudio.shared.play(.clockChime)
            }
        }
    }

    func render(into fb: inout LCDFramebuffer) {
        fb.clear(0)
        let now = Date()
        let cal = Calendar.current
        let comps = cal.dateComponents([.year, .month, .day, .hour, .minute, .second, .weekday], from: now)
        let rawHour = comps.hour ?? 0
        let minute = comps.minute ?? 0
        let second = comps.second ?? 0
        let day = comps.day ?? 1
        let month = comps.month ?? 1
        let year = comps.year ?? 2026
        let weekdayIdx = comps.weekday ?? 1

        let weekdayNames = ["CN", "THU 2", "THU 3", "THU 4", "THU 5", "THU 6", "THU 7"]
        let weekdayText = weekdayNames[(weekdayIdx - 1) % 7]

        // Top status bar
        fb.fillRect(x: 0, y: 0, w: 64, h: 7, value: 3)
        fb.drawText(weekdayText, x: 2, y: 1, value: 0, compact: true)

        let modeTag = use24Hour ? "24H" : (rawHour >= 12 ? "PM" : "AM")
        fb.drawText(modeTag, x: 44, y: 1, value: 0, compact: true)
        if chimeEnabled {
            fb.drawBitmap(x: 57, y: 1, rows: bellIcon, value: 0)
        }

        // Giant HH:MM digits
        let displayHour: Int
        if use24Hour {
            displayHour = rawHour
        } else {
            let h12 = rawHour % 12
            displayHour = h12 == 0 ? 12 : h12
        }

        let hh = String(format: "%02d", displayHour)
        let mm = String(format: "%02d", minute)
        let hChars = Array(hh)
        let mChars = Array(mm)

        // Centered layout: 10+2+10 + 2(gap) + 2(colon) + 2(gap) + 10+2+10 = 50 -> start x = 7
        let startY = 12
        BitmapFont.drawClockDigit(hChars[0], into: &fb, x: 6, y: startY, value: 3)
        BitmapFont.drawClockDigit(hChars[1], into: &fb, x: 18, y: startY, value: 3)

        // Blinking colon
        if second % 2 == 0 || animTime.truncatingRemainder(dividingBy: 1.0) < 0.55 {
            fb.fillRect(x: 31, y: startY + 4, w: 2, h: 3, value: 3)
            fb.fillRect(x: 31, y: startY + 10, w: 2, h: 3, value: 3)
        }

        BitmapFont.drawClockDigit(mChars[0], into: &fb, x: 36, y: startY, value: 3)
        BitmapFont.drawClockDigit(mChars[1], into: &fb, x: 48, y: startY, value: 3)

        // Seconds progress bar
        fb.drawProgressBar(x: 6, y: 31, w: 41, h: 5, ratio: CGFloat(second) / 59.0)
        fb.drawText(String(format: "%02d", second), x: 50, y: 31, value: 3, compact: true)

        // Date footer
        fb.drawHLine(x: 2, y: 38, length: 60, value: 1)
        let dateStr = String(format: "%02d/%02d/%04d", day, month, year)
        fb.drawCenteredText(dateStr, y: 41, value: 3, compact: true)

        if inverted {
            fb.invertAll()
        }
    }

    func handleButton(_ button: ConsoleButton) -> Bool {
        switch button {
        case .a:
            use24Hour.toggle()
            UserDefaults.standard.set(use24Hour, forKey: "pocketretro.clock24h")
            ChiptuneAudio.shared.play(.click)
            return true
        case .up, .down:
            chimeEnabled.toggle()
            UserDefaults.standard.set(chimeEnabled, forKey: "pocketretro.clockChime")
            ChiptuneAudio.shared.play(chimeEnabled ? .clockChime : .click)
            return true
        case .left, .right, .select:
            inverted.toggle()
            ChiptuneAudio.shared.play(.click)
            return true
        default:
            return false
        }
    }
}
