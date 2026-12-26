import Foundation

/// Mode 2: Rắn Săn Mồi (Classic dot-matrix Snake with queued D-pad input, high score, and wrap/wall toggle).
final class SnakeMode: ConsoleModeController {
    private enum Phase {
        case title
        case playing
        case paused
        case gameOver
    }

    private enum Direction {
        case up, down, left, right

        func isOpposite(of other: Direction) -> Bool {
            switch (self, other) {
            case (.up, .down), (.down, .up), (.left, .right), (.right, .left):
                return true
            default:
                return false
            }
        }
    }

    private struct Point: Equatable {
        var x: Int
        var y: Int
    }

    private let gridW = 30
    private let gridH = 18
    private let arenaX = 2
    private let arenaY = 10
    private let highScoreKey = "pocketretro.snakeHighScore"

    private var phase: Phase = .title
    private var snake: [Point] = []
    private var direction: Direction = .right
    private var inputQueue: [Direction] = []
    private var food = Point(x: 20, y: 9)
    private var bonusFood: Point?
    private var bonusTimer: TimeInterval = 0
    private var score = 0
    private var highScore = 0
    private var wrapWalls = false
    private var tickAccumulator: TimeInterval = 0
    private var animTime: TimeInterval = 0
    private var beatHighScore = false

    init() {
        highScore = UserDefaults.standard.integer(forKey: highScoreKey)
        resetGame()
        phase = .title
    }

    private func resetGame() {
        snake = [
            Point(x: 10, y: 9),
            Point(x: 9, y: 9),
            Point(x: 8, y: 9),
            Point(x: 7, y: 9)
        ]
        direction = .right
        inputQueue.removeAll()
        score = 0
        beatHighScore = false
        bonusFood = nil
        bonusTimer = 0
        tickAccumulator = 0
        spawnFood()
    }

    private var stepInterval: TimeInterval {
        let speedBonus = min(0.11, Double(score) * 0.004)
        return max(0.065, 0.175 - speedBonus)
    }

    private func spawnFood() {
        var candidates: [Point] = []
        candidates.reserveCapacity(gridW * gridH)
        for y in 0..<gridH {
            for x in 0..<gridW {
                let p = Point(x: x, y: y)
                if !snake.contains(p) && bonusFood != p {
                    candidates.append(p)
                }
            }
        }
        if let pick = candidates.randomElement() {
            food = pick
        }
    }

    private func spawnBonus() {
        guard bonusFood == nil else { return }
        for _ in 0..<40 {
            let p = Point(x: Int.random(in: 0..<gridW), y: Int.random(in: 0..<gridH))
            if !snake.contains(p) && p != food {
                bonusFood = p
                bonusTimer = 7.0
                return
            }
        }
    }

    func update(dt: TimeInterval) {
        animTime += dt
        guard phase == .playing else { return }

        if bonusFood != nil {
            bonusTimer -= dt
            if bonusTimer <= 0 {
                bonusFood = nil
            }
        }

        tickAccumulator += dt
        while tickAccumulator >= stepInterval {
            tickAccumulator -= stepInterval
            step()
            if phase != .playing { break }
        }
    }

    private func step() {
        if let nextDir = inputQueue.first {
            inputQueue.removeFirst()
            if !nextDir.isOpposite(of: direction) {
                direction = nextDir
            }
        }

        guard var head = snake.first else { return }
        switch direction {
        case .up: head.y -= 1
        case .down: head.y += 1
        case .left: head.x -= 1
        case .right: head.x += 1
        }

        if wrapWalls {
            if head.x < 0 { head.x = gridW - 1 }
            if head.x >= gridW { head.x = 0 }
            if head.y < 0 { head.y = gridH - 1 }
            if head.y >= gridH { head.y = 0 }
        } else {
            if head.x < 0 || head.x >= gridW || head.y < 0 || head.y >= gridH {
                triggerGameOver()
                return
            }
        }

        // Allow moving into tail if not growing
        let bodyCheck = Array(snake.dropLast())
        if bodyCheck.contains(head) {
            triggerGameOver()
            return
        }

        snake.insert(head, at: 0)

        if head == food {
            score += 1
            if score > highScore {
                highScore = score
                beatHighScore = true
                UserDefaults.standard.set(highScore, forKey: highScoreKey)
            }
            ChiptuneAudio.shared.play(.snakeEat)
            Haptics.tap()
            spawnFood()
            if score % 5 == 0 {
                spawnBonus()
            }
        } else if let bf = bonusFood, head == bf {
            score += 3
            bonusFood = nil
            if score > highScore {
                highScore = score
                beatHighScore = true
                UserDefaults.standard.set(highScore, forKey: highScoreKey)
            }
            ChiptuneAudio.shared.play(.snakeHighScore)
            Haptics.success()
        } else {
            snake.removeLast()
        }
    }

    private func triggerGameOver() {
        phase = .gameOver
        if beatHighScore {
            ChiptuneAudio.shared.play(.snakeHighScore)
        } else {
            ChiptuneAudio.shared.play(.snakeGameOver)
        }
        Haptics.error()
    }

    func render(into fb: inout LCDFramebuffer) {
        fb.clear(0)

        // HUD
        fb.fillRect(x: 0, y: 0, w: 64, h: 8, value: 3)
        fb.drawText("SC:\(score)", x: 2, y: 1, value: 0, compact: true)
        let hiText = "HI:\(highScore)"
        let hiW = BitmapFont.measureWidth(hiText, compact: true)
        fb.drawText(hiText, x: 62 - hiW, y: 1, value: 0, compact: true)

        // Bordered arena
        if wrapWalls {
            for px in stride(from: arenaX - 1, to: arenaX + gridW * 2 + 1, by: 2) {
                fb.setPixel(x: px, y: arenaY - 1, value: 2)
                fb.setPixel(x: px, y: arenaY + gridH * 2, value: 2)
            }
            for py in stride(from: arenaY - 1, to: arenaY + gridH * 2 + 1, by: 2) {
                fb.setPixel(x: arenaX - 1, y: py, value: 2)
                fb.setPixel(x: arenaX + gridW * 2, y: py, value: 2)
            }
        } else {
            fb.strokeRect(x: arenaX - 1, y: arenaY - 1, w: gridW * 2 + 2, h: gridH * 2 + 2, value: 3)
        }

        if phase == .title {
            fb.drawCenteredText("RAN SAN MOI", y: 14, value: 3, compact: false)
            let modeLabel = wrapWalls ? "< XUYEN TUONG >" : "< CO TUONG >"
            fb.drawCenteredText(modeLabel, y: 26, value: 2, compact: true)
            if Int(animTime * 3) % 2 == 0 {
                fb.drawCenteredText("BAM A DE CHOI", y: 36, value: 3, compact: true)
            }
            return
        }

        // Draw food (pulsing)
        let fx = arenaX + food.x * 2
        let fy = arenaY + food.y * 2
        if Int(animTime * 6) % 2 == 0 {
            fb.fillRect(x: fx, y: fy, w: 2, h: 2, value: 3)
        } else {
            fb.setPixel(x: fx, y: fy, value: 3)
            fb.setPixel(x: fx + 1, y: fy + 1, value: 3)
        }

        // Draw bonus star food
        if let bf = bonusFood, Int(animTime * 9) % 2 == 0 {
            let bx = arenaX + bf.x * 2
            let by = arenaY + bf.y * 2
            fb.fillRect(x: bx, y: by, w: 2, h: 2, value: 3)
            fb.setPixel(x: bx - 1, y: by, value: 1)
            fb.setPixel(x: bx + 2, y: by + 1, value: 1)
        }

        // Draw snake segments (2x2 dots with subtle head shade)
        for (i, seg) in snake.enumerated() {
            let sx = arenaX + seg.x * 2
            let sy = arenaY + seg.y * 2
            if i == 0 {
                fb.fillRect(x: sx, y: sy, w: 2, h: 2, value: 3)
            } else {
                let shade: UInt8 = (i % 2 == 0) ? 3 : 2
                fb.fillRect(x: sx, y: sy, w: 2, h: 2, value: shade)
            }
        }

        if phase == .paused {
            fb.fillRect(x: 13, y: 21, w: 38, h: 11, value: 0)
            fb.strokeRect(x: 13, y: 21, w: 38, h: 11, value: 3)
            fb.drawCenteredText("TAM DUNG", y: 24, value: 3, compact: true)
        } else if phase == .gameOver {
            fb.fillRect(x: 10, y: 16, w: 44, h: 21, value: 0)
            fb.strokeRect(x: 10, y: 16, w: 44, h: 21, value: 3)
            fb.drawCenteredText(beatHighScore ? "KY LUC MOI!" : "THUA ROI!", y: 19, value: 3, compact: true)
            fb.drawCenteredText("DIEM: \(score)", y: 26, value: 2, compact: true)
            if Int(animTime * 3) % 2 == 0 {
                fb.drawCenteredText("A: CHOI LAI", y: 31, value: 3, compact: true)
            }
        }
    }

    func handleButton(_ button: ConsoleButton) -> Bool {
        switch phase {
        case .title:
            switch button {
            case .left, .right, .up, .down:
                wrapWalls.toggle()
                ChiptuneAudio.shared.play(.click)
                return true
            case .a, .select:
                resetGame()
                phase = .playing
                ChiptuneAudio.shared.play(.select)
                return true
            default:
                return false
            }

        case .playing:
            switch button {
            case .up: enqueue(.up); return true
            case .down: enqueue(.down); return true
            case .left: enqueue(.left); return true
            case .right: enqueue(.right); return true
            case .select, .a:
                phase = .paused
                ChiptuneAudio.shared.play(.click)
                return true
            default:
                return false
            }

        case .paused:
            if button == .select || button == .a {
                phase = .playing
                ChiptuneAudio.shared.play(.click)
                return true
            }
            return false

        case .gameOver:
            if button == .a || button == .select {
                resetGame()
                phase = .playing
                ChiptuneAudio.shared.play(.select)
                return true
            }
            return false
        }
    }

    private func enqueue(_ dir: Direction) {
        let last = inputQueue.last ?? direction
        if dir != last && !dir.isOpposite(of: last) && inputQueue.count < 2 {
            inputQueue.append(dir)
        }
    }
}
