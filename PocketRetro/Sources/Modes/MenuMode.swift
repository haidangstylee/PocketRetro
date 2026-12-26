import Foundation

/// Home launcher showing 4 big pixel-art mode cards inside the 64x48 dot-matrix LCD.
final class MenuMode: ConsoleModeController {
    private var selectedIndex = 0
    private var animTime: TimeInterval = 0
    private let onSelect: (ConsoleMode) -> Void

    private struct Card {
        let mode: ConsoleMode
        let label: String
        let icon: [String]
    }

    private let cards: [Card] = [
        Card(mode: .pet, label: "THU AO", icon: [
            "  #  #  ",
            " ###### ",
            "# #  # #",
            "#  ##  #",
            " ###### ",
            "  #  #  "
        ]),
        Card(mode: .snake, label: "RAN", icon: [
            " #####  ",
            "     #  ",
            " ### #  ",
            " # # # #",
            " # ### #",
            " #      "
        ]),
        Card(mode: .clock, label: "GIO", icon: [
            "  ####  ",
            " # #  # ",
            " # #  # ",
            " # ## # ",
            " #    # ",
            "  ####  "
        ]),
        Card(mode: .led, label: "LED", icon: [
            "########",
            "# # ## #",
            "# #  # #",
            "# #  # #",
            "# # ## #",
            "########"
        ])
    ]

    init(onSelect: @escaping (ConsoleMode) -> Void) {
        self.onSelect = onSelect
    }

    func update(dt: TimeInterval) {
        animTime += dt
    }

    func render(into fb: inout LCDFramebuffer) {
        fb.clear(0)
        // Top header bar
        fb.fillRect(x: 0, y: 0, w: 64, h: 8, value: 3)
        fb.drawCenteredText("POCKET RETRO", y: 1, value: 0, compact: true)

        // 2x2 mode grid
        let positions = [(2, 10), (33, 10), (2, 29), (33, 29)]
        let blink = Int(animTime * 4) % 2 == 0
        for (i, card) in cards.enumerated() {
            let (px, py) = positions[i]
            let isSelected = (i == selectedIndex)
            if isSelected {
                fb.fillRect(x: px, y: py, w: 29, h: 17, value: 3)
                fb.drawBitmap(x: px + 10, y: py + 2, rows: card.icon, value: blink ? 0 : 1)
                let tw = BitmapFont.measureWidth(card.label, compact: true)
                fb.drawText(card.label, x: px + (29 - tw) / 2, y: py + 10, value: 0, compact: true)
            } else {
                fb.strokeRect(x: px, y: py, w: 29, h: 17, value: 2)
                fb.drawBitmap(x: px + 10, y: py + 2, rows: card.icon, value: 3)
                let tw = BitmapFont.measureWidth(card.label, compact: true)
                fb.drawText(card.label, x: px + (29 - tw) / 2, y: py + 10, value: 3, compact: true)
            }
        }
    }

    func handleButton(_ button: ConsoleButton) -> Bool {
        switch button {
        case .left:
            selectedIndex = (selectedIndex % 2 == 0) ? selectedIndex + 1 : selectedIndex - 1
            ChiptuneAudio.shared.play(.click)
            return true
        case .right:
            selectedIndex = (selectedIndex % 2 == 0) ? selectedIndex + 1 : selectedIndex - 1
            ChiptuneAudio.shared.play(.click)
            return true
        case .up, .down:
            selectedIndex = (selectedIndex + 2) % 4
            ChiptuneAudio.shared.play(.click)
            return true
        case .a, .select:
            ChiptuneAudio.shared.play(.select)
            onSelect(cards[selectedIndex].mode)
            return true
        default:
            return false
        }
    }
}
