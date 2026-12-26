import Foundation
import CoreGraphics

/// Mode 1: Thú Ảo (Virtual Pet) with pixel animations, care actions, and persistent stats.
final class VirtualPetMode: ConsoleModeController {
    private enum Action: Int, CaseIterable {
        case feed = 0
        case play = 1
        case sleep = 2
        case clean = 3
        case stats = 4

        var label: String {
            switch self {
            case .feed: return "AN"
            case .play: return "CHOI"
            case .sleep: return "NGU"
            case .clean: return "TAM"
            case .stats: return "TT"
            }
        }
    }

    private enum Mood {
        case idle, happy, eating, sleeping, cleaning, sick
    }

    private let defaultsKey = "pocketretro.virtualPetState"
    private var hunger: Float = 82
    private var happiness: Float = 78
    private var energy: Float = 85
    private var hygiene: Float = 88
    private var ageHours: Float = 1
    private var poopCount: Int = 0
    private var isSleeping: Bool = false

    private var selectedAction: Int = 0
    private var mood: Mood = .idle
    private var moodTimer: TimeInterval = 0
    private var animTime: TimeInterval = 0
    private var decayTimer: TimeInterval = 0
    private var showStats = false
    private var toastText: String = ""
    private var toastTimer: TimeInterval = 0
    private var jumpOffset: Int = 0

    // Adorable 16x14 pixel pet sprites
    private let spriteIdleA = [
        "   ##      ##   ",
        "  #  #    #  #  ",
        "  ####    ####  ",
        " ##..######..## ",
        " #............# ",
        "#..##......##..#",
        "#..##......##..#",
        "#..............#",
        "#....#.##.#....#",
        " #....####....# ",
        "  ##........##  ",
        "  #..######..#  ",
        "  ###      ###  ",
        "                "
    ]

    private let spriteIdleB = [
        "                ",
        "   ##      ##   ",
        "  #  ######  #  ",
        " ##..######..## ",
        " #............# ",
        "#..##......##..#",
        "#..............#",
        "#..............#",
        "#....#.##.#....#",
        " #....####....# ",
        "  ##........##  ",
        "   ##      ##   ",
        "   ###    ###   ",
        "                "
    ]

    private let spriteHappy = [
        "   ##      ##   ",
        "  #  ######  #  ",
        " ##..######..## ",
        " #............# ",
        "#..#.#....#.#..#",
        "#.#...#..#...#.#",
        "#..............#",
        "#...##....##...#",
        " #...######...# ",
        "  ##........##  ",
        "  #..######..#  ",
        " ###        ### ",
        "                ",
        "                "
    ]

    private let spriteEat = [
        "   ##      ##   ",
        "  #  ######  #  ",
        " ##..######..## ",
        " #............# ",
        "#..##......##..#",
        "#..............#",
        "#.....####.....#",
        "#....#    #....#",
        "#....#    #....#",
        " #....####....# ",
        "  ##........##  ",
        "   ###    ###   ",
        "                ",
        "                "
    ]

    private let spriteSleep = [
        "                ",
        "                ",
        "   ##      ##   ",
        "  ############  ",
        " ##..........## ",
        "#..###....###..#",
        "#..............#",
        "#.....####.....#",
        " ##..........## ",
        "  ############  ",
        "  ###      ###  ",
        "                ",
        "                ",
        "                "
    ]

    private let spriteSick = [
        "   ##      ##   ",
        "  #  ######  #  ",
        " ##..######..## ",
        " #............# ",
        "#.#.#......#.#.#",
        "#..#........#..#",
        "#.#.#......#.#.#",
        "#..............#",
        "#.....####.....#",
        " #...#    #...# ",
        "  ##........##  ",
        "  ###      ###  ",
        "                ",
        "                "
    ]

    private let iconPoop = [
        "  #  ",
        " ### ",
        "#####",
        " ### "
    ]

    private let iconHeart = [
        " # # ",
        "#####",
        " ### ",
        "  #  "
    ]

    private let iconFood = [
        " ### ",
        "# # #",
        "#####",
        " ### "
    ]

    init() {
        loadState()
    }

    func onEnter() {
        mood = isSleeping ? .sleeping : (isSick ? .sick : .idle)
    }

    func onExit() {
        saveState()
    }

    private var isSick: Bool {
        hunger < 22 || hygiene < 22 || energy < 18
    }

    func update(dt: TimeInterval) {
        animTime += dt

        if toastTimer > 0 {
            toastTimer = max(0, toastTimer - dt)
        }

        if moodTimer > 0 {
            moodTimer -= dt
            if moodTimer <= 0 {
                mood = isSleeping ? .sleeping : (isSick ? .sick : .idle)
            }
        }

        if jumpOffset > 0 {
            if Int(animTime * 12) % 2 == 0 {
                jumpOffset = max(0, jumpOffset - 1)
            }
        }

        // Gradual real-time decay (every 5 seconds while open)
        decayTimer += dt
        if decayTimer >= 5.0 {
            decayTimer = 0
            ageHours += 0.05
            if isSleeping {
                energy = min(100, energy + 4.5)
                hunger = max(0, hunger - 0.5)
                hygiene = max(0, hygiene - 0.3)
                if energy >= 100 {
                    isSleeping = false
                    mood = .happy
                    moodTimer = 2.0
                    showToast("DAY ROI!")
                    ChiptuneAudio.shared.play(.petHappy)
                }
            } else {
                hunger = max(0, hunger - 1.1)
                happiness = max(0, happiness - 0.9)
                energy = max(0, energy - 0.7)
                hygiene = max(0, hygiene - 0.8)
                if hygiene < 62 && poopCount < 2 && Int.random(in: 0..<10) == 0 {
                    poopCount += 1
                }
                if mood == .idle && isSick {
                    mood = .sick
                }
            }
            saveState()
        }
    }

    func render(into fb: inout LCDFramebuffer) {
        fb.clear(0)

        if showStats {
            renderStats(into: &fb)
            return
        }

        // Top HUD bar
        fb.fillRect(x: 0, y: 0, w: 64, h: 7, value: 3)
        let lvl = max(1, Int(ageHours / 3) + 1)
        fb.drawText("LV\(lvl)", x: 2, y: 1, value: 0, compact: true)
        fb.drawText(isSleeping ? "ZZZ" : (isSick ? "MET!" : "THU AO"), x: 22, y: 1, value: 0, compact: true)

        // Subtle health dot bars on right of HUD
        let avg = Int((hunger + happiness + energy + hygiene) / 4.0)
        fb.drawText("\(avg)", x: 51, y: 1, value: 0, compact: true)

        // Dim background stripes if sleeping
        if isSleeping {
            for y in stride(from: 9, to: 37, by: 4) {
                for x in stride(from: 2, to: 62, by: 4) {
                    fb.setPixel(x: x, y: y, value: 1)
                }
            }
        }

        // Toast message banner
        if toastTimer > 0 {
            fb.fillRect(x: 10, y: 9, w: 44, h: 7, value: 2)
            fb.drawCenteredText(toastText, y: 10, value: 0, compact: true)
        }

        // Floor shadow line
        fb.drawHLine(x: 6, y: 34, length: 52, value: 1)

        // Pet sprite centered with idle bounce
        let bob = isSleeping ? 0 : (Int(animTime * 2.2) % 2 == 0 ? 0 : -1)
        let sway = isSleeping ? 0 : Int(sin(animTime * 1.4) * 3.0)
        let px = 24 + sway
        let py = 18 + bob - jumpOffset

        let sprite: [String]
        switch mood {
        case .idle:
            sprite = Int(animTime * 2.2) % 2 == 0 ? spriteIdleA : spriteIdleB
        case .happy:
            sprite = spriteHappy
        case .eating:
            sprite = Int(animTime * 6) % 2 == 0 ? spriteEat : spriteIdleA
        case .sleeping:
            sprite = spriteSleep
        case .cleaning:
            sprite = spriteHappy
        case .sick:
            sprite = spriteSick
        }

        // Render pet (fill '#' as 3, '.' as 0 or 1 so interior reads cute and solid)
        for (ry, row) in sprite.enumerated() {
            for (rx, ch) in row.enumerated() {
                if ch == "#" {
                    fb.setPixel(x: px + rx, y: py + ry, value: 3)
                } else if ch == "." {
                    fb.setPixel(x: px + rx, y: py + ry, value: 1)
                }
            }
        }

        // Mood particles
        if mood == .happy {
            let hx = (Int(animTime * 5) % 2 == 0) ? 46 : 44
            fb.drawBitmap(x: hx, y: 13, rows: iconHeart, value: 3)
        } else if mood == .eating {
            fb.drawBitmap(x: px - 7, y: 27, rows: iconFood, value: 3)
        } else if mood == .sleeping {
            let zy = 14 - (Int(animTime * 2.5) % 3)
            fb.drawText("Z", x: 42, y: zy, value: 3, compact: true)
            fb.drawText("Z", x: 47, y: zy - 3, value: 2, compact: true)
        } else if mood == .cleaning {
            let spark = Int(animTime * 7) % 2
            fb.setPixel(x: 16, y: 16 + spark * 2, value: 3)
            fb.setPixel(x: 47, y: 18 - spark * 2, value: 3)
            fb.setPixel(x: 42, y: 12 + spark, value: 2)
        }

        // Poop sprites if dirty
        for i in 0..<poopCount {
            fb.drawBitmap(x: 8 + i * 7, y: 29, rows: iconPoop, value: 3)
        }

        // Bottom 5-button action dock
        fb.drawHLine(x: 0, y: 38, length: 64, value: 2)
        let actions = Action.allCases
        let slotW = 12
        for (i, action) in actions.enumerated() {
            let sx = 2 + i * slotW
            let selected = (i == selectedAction)
            if selected {
                fb.fillRect(x: sx, y: 40, w: 11, h: 7, value: 3)
                let tw = BitmapFont.measureWidth(action.label, compact: true)
                let tx = sx + max(0, (11 - tw) / 2)
                if tw <= 11 {
                    fb.drawText(action.label, x: tx, y: 41, value: 0, compact: true)
                } else {
                    fb.drawText(String(action.label.prefix(2)), x: sx + 2, y: 41, value: 0, compact: true)
                }
            } else {
                let short = action == .play ? "CH" : (action == .sleep ? "NG" : (action == .clean ? "TM" : action.label))
                let tw = BitmapFont.measureWidth(short, compact: true)
                fb.drawText(short, x: sx + max(0, (11 - tw) / 2), y: 41, value: 3, compact: true)
            }
        }
    }

    private func renderStats(into fb: inout LCDFramebuffer) {
        fb.fillRect(x: 0, y: 0, w: 64, h: 7, value: 3)
        fb.drawCenteredText("THONG SO", y: 1, value: 0, compact: true)

        let rows: [(String, Float)] = [
            ("NO", hunger),
            ("VUI", happiness),
            ("LUC", energy),
            ("SAC", hygiene)
        ]

        for (i, item) in rows.enumerated() {
            let y = 10 + i * 7
            fb.drawText(item.0, x: 3, y: y, value: 3, compact: true)
            fb.drawProgressBar(x: 18, y: y, w: 32, h: 5, ratio: CGFloat(item.1 / 100.0))
            fb.drawText("\(Int(item.1))", x: 52, y: y, value: 3, compact: true)
        }

        let days = Int(ageHours / 24)
        let hrs = Int(ageHours) % 24
        fb.drawCenteredText("\(days)D \(hrs)H  B:RA", y: 40, value: 2, compact: true)
    }

    private func showToast(_ text: String) {
        toastText = text
        toastTimer = 1.6
    }

    func handleButton(_ button: ConsoleButton) -> Bool {
        if showStats {
            if button == .a || button == .b || button == .select {
                showStats = false
                ChiptuneAudio.shared.play(.click)
                return true
            }
            return false
        }

        switch button {
        case .left:
            selectedAction = (selectedAction + Action.allCases.count - 1) % Action.allCases.count
            ChiptuneAudio.shared.play(.click)
            return true
        case .right:
            selectedAction = (selectedAction + 1) % Action.allCases.count
            ChiptuneAudio.shared.play(.click)
            return true
        case .up:
            if !isSleeping {
                jumpOffset = 4
                mood = .happy
                moodTimer = 0.8
                happiness = min(100, happiness + 1)
                ChiptuneAudio.shared.play(.petHappy)
            }
            return true
        case .a:
            triggerAction(Action.allCases[selectedAction])
            return true
        case .select:
            showStats = true
            ChiptuneAudio.shared.play(.select)
            return true
        default:
            return false
        }
    }

    private func triggerAction(_ action: Action) {
        switch action {
        case .feed:
            if isSleeping {
                showToast("DANG NGU")
                ChiptuneAudio.shared.play(.petError)
                return
            }
            hunger = min(100, hunger + 24)
            happiness = min(100, happiness + 6)
            energy = min(100, energy + 4)
            mood = .eating
            moodTimer = 1.8
            showToast("NGON QUA!")
            ChiptuneAudio.shared.play(.petFeed)

        case .play:
            if isSleeping || energy < 12 {
                showToast("CAN NGU!")
                ChiptuneAudio.shared.play(.petError)
                return
            }
            happiness = min(100, happiness + 22)
            energy = max(0, energy - 10)
            hunger = max(0, hunger - 6)
            jumpOffset = 5
            mood = .happy
            moodTimer = 1.8
            showToast("VUI QUA!")
            ChiptuneAudio.shared.play(.petHappy)

        case .sleep:
            isSleeping.toggle()
            mood = isSleeping ? .sleeping : (isSick ? .sick : .idle)
            moodTimer = 0
            showToast(isSleeping ? "NGU NGON" : "XIN CHAO")
            ChiptuneAudio.shared.play(isSleeping ? .petSleep : .select)

        case .clean:
            hygiene = 100
            poopCount = 0
            happiness = min(100, happiness + 10)
            mood = .cleaning
            moodTimer = 1.8
            showToast("SACH SE!")
            ChiptuneAudio.shared.play(.petClean)

        case .stats:
            showStats = true
            ChiptuneAudio.shared.play(.select)
        }
        saveState()
    }

    private func saveState() {
        let dict: [String: Any] = [
            "hunger": hunger,
            "happiness": happiness,
            "energy": energy,
            "hygiene": hygiene,
            "ageHours": ageHours,
            "poopCount": poopCount,
            "isSleeping": isSleeping,
            "savedAt": Date().timeIntervalSince1970
        ]
        UserDefaults.standard.set(dict, forKey: defaultsKey)
    }

    private func loadState() {
        guard let dict = UserDefaults.standard.dictionary(forKey: defaultsKey) else { return }
        hunger = dict["hunger"] as? Float ?? 82
        happiness = dict["happiness"] as? Float ?? 78
        energy = dict["energy"] as? Float ?? 85
        hygiene = dict["hygiene"] as? Float ?? 88
        ageHours = dict["ageHours"] as? Float ?? 1
        poopCount = dict["poopCount"] as? Int ?? 0
        isSleeping = dict["isSleeping"] as? Bool ?? false

        if let savedAt = dict["savedAt"] as? TimeInterval {
            let elapsedHours = Float(max(0, min(72, (Date().timeIntervalSince1970 - savedAt) / 3600.0)))
            ageHours += elapsedHours
            if isSleeping {
                energy = min(100, energy + elapsedHours * 18)
                hunger = max(18, hunger - elapsedHours * 2.5)
            } else {
                hunger = max(18, hunger - elapsedHours * 4.0)
                happiness = max(20, happiness - elapsedHours * 3.5)
                hygiene = max(22, hygiene - elapsedHours * 3.0)
            }
        }
    }
}
