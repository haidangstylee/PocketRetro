import UIKit

/// Crisp hand-pixelated 4x5/5x7 bitmap font for retro UI + Vietnamese rasterizer for LED marquee.
enum BitmapFont {
    // 3x5 compact font (ideal for HUD, score, date)
    private static let font3x5: [Character: [String]] = [
        "0": ["###", "# #", "# #", "# #", "###"],
        "1": [" # ", "## ", " # ", " # ", "###"],
        "2": ["###", "  #", "###", "#  ", "###"],
        "3": ["###", "  #", "###", "  #", "###"],
        "4": ["# #", "# #", "###", "  #", "  #"],
        "5": ["###", "#  ", "###", "  #", "###"],
        "6": ["###", "#  ", "###", "# #", "###"],
        "7": ["###", "  #", "  #", " # ", " # "],
        "8": ["###", "# #", "###", "# #", "###"],
        "9": ["###", "# #", "###", "  #", "###"],
        "A": [" # ", "# #", "###", "# #", "# #"],
        "B": ["## ", "# #", "## ", "# #", "## "],
        "C": ["###", "#  ", "#  ", "#  ", "###"],
        "D": ["## ", "# #", "# #", "# #", "## "],
        "E": ["###", "#  ", "## ", "#  ", "###"],
        "F": ["###", "#  ", "## ", "#  ", "#  "],
        "G": ["###", "#  ", "# #", "# #", "###"],
        "H": ["# #", "# #", "###", "# #", "# #"],
        "I": ["###", " # ", " # ", " # ", "###"],
        "J": ["  #", "  #", "  #", "# #", "###"],
        "K": ["# #", "# #", "## ", "# #", "# #"],
        "L": ["#  ", "#  ", "#  ", "#  ", "###"],
        "M": ["# #", "###", "###", "# #", "# #"],
        "N": ["# #", "###", "###", "###", "# #"],
        "O": ["###", "# #", "# #", "# #", "###"],
        "P": ["###", "# #", "###", "#  ", "#  "],
        "Q": ["###", "# #", "# #", "###", "  #"],
        "R": ["## ", "# #", "## ", "# #", "# #"],
        "S": ["###", "#  ", "###", "  #", "###"],
        "T": ["###", " # ", " # ", " # ", " # "],
        "U": ["# #", "# #", "# #", "# #", "###"],
        "V": ["# #", "# #", "# #", "# #", " # "],
        "W": ["# #", "# #", "###", "###", "# #"],
        "X": ["# #", "# #", " # ", "# #", "# #"],
        "Y": ["# #", "# #", " # ", " # ", " # "],
        "Z": ["###", "  #", " # ", "#  ", "###"],
        ":": ["   ", " # ", "   ", " # ", "   "],
        ".": ["   ", "   ", "   ", "   ", " # "],
        ",": ["   ", "   ", "   ", " # ", "#  "],
        "-": ["   ", "   ", "###", "   ", "   "],
        "+": ["   ", " # ", "###", " # ", "   "],
        "/": ["  #", "  #", " # ", "#  ", "#  "],
        "!": [" # ", " # ", " # ", "   ", " # "],
        "?": ["###", "  #", " # ", "   ", " # "],
        "%": ["# #", "  #", " # ", "#  ", "# #"],
        ">": ["#  ", " # ", "  #", " # ", "#  "],
        "<": ["  #", " # ", "#  ", " # ", "  #"],
        "=": ["   ", "###", "   ", "###", "   "],
        " ": ["   ", "   ", "   ", "   ", "   "]
    ]

    // 4x6 standard retro font
    private static let font4x6: [Character: [String]] = [
        "0": [" ## ", "#  #", "#  #", "#  #", "#  #", " ## "],
        "1": ["  # ", " ## ", "  # ", "  # ", "  # ", " ###"],
        "2": ["### ", "   #", " ## ", "#   ", "#   ", "####"],
        "3": ["### ", "   #", " ## ", "   #", "   #", "### "],
        "4": ["#  #", "#  #", "####", "   #", "   #", "   #"],
        "5": ["####", "#   ", "### ", "   #", "   #", "### "],
        "6": [" ###", "#   ", "### ", "#  #", "#  #", " ## "],
        "7": ["####", "   #", "  # ", " #  ", " #  ", " #  "],
        "8": [" ## ", "#  #", " ## ", "#  #", "#  #", " ## "],
        "9": [" ## ", "#  #", " ###", "   #", "   #", " ## "],
        "A": [" ## ", "#  #", "####", "#  #", "#  #", "#  #"],
        "B": ["### ", "#  #", "### ", "#  #", "#  #", "### "],
        "C": [" ###", "#   ", "#   ", "#   ", "#   ", " ###"],
        "D": ["### ", "#  #", "#  #", "#  #", "#  #", "### "],
        "E": ["####", "#   ", "### ", "#   ", "#   ", "####"],
        "F": ["####", "#   ", "### ", "#   ", "#   ", "#   "],
        "G": [" ###", "#   ", "# ##", "#  #", "#  #", " ###"],
        "H": ["#  #", "#  #", "####", "#  #", "#  #", "#  #"],
        "I": ["###", " # ", " # ", " # ", " # ", "###"],
        "J": ["  ##", "   #", "   #", "#  #", "#  #", " ## "],
        "K": ["#  #", "# # ", "##  ", "# # ", "#  #", "#  #"],
        "L": ["#   ", "#   ", "#   ", "#   ", "#   ", "####"],
        "M": ["#   #", "## ##", "# # #", "#   #", "#   #", "#   #"],
        "N": ["#  #", "## #", "# ##", "#  #", "#  #", "#  #"],
        "O": [" ## ", "#  #", "#  #", "#  #", "#  #", " ## "],
        "P": ["### ", "#  #", "### ", "#   ", "#   ", "#   "],
        "Q": [" ## ", "#  #", "#  #", "# ##", "#  #", " ###"],
        "R": ["### ", "#  #", "### ", "# # ", "#  #", "#  #"],
        "S": [" ###", "#   ", " ## ", "   #", "   #", "### "],
        "T": ["#####", "  #  ", "  #  ", "  #  ", "  #  ", "  #  "],
        "U": ["#  #", "#  #", "#  #", "#  #", "#  #", " ## "],
        "V": ["#   #", "#   #", "#   #", " # # ", " # # ", "  #  "],
        "W": ["#   #", "#   #", "#   #", "# # #", "## ##", "#   #"],
        "X": ["#  #", "#  #", " ## ", " ## ", "#  #", "#  #"],
        "Y": ["#   #", "#   #", " # # ", "  #  ", "  #  ", "  #  "],
        "Z": ["####", "   #", "  # ", " #  ", "#   ", "####"],
        ":": [" ", "#", " ", " ", "#", " "],
        ".": [" ", " ", " ", " ", " ", "#"],
        ",": ["  ", "  ", "  ", "  ", " #", "# "],
        "-": ["   ", "   ", "###", "   ", "   ", "   "],
        "+": ["   ", " # ", "###", " # ", "   ", "   "],
        "/": ["   #", "  # ", "  # ", " #  ", "#   ", "    "],
        "!": ["#", "#", "#", "#", " ", "#"],
        "?": ["### ", "   #", "  # ", " #  ", "    ", " #  "],
        ">": ["#  ", " # ", "  #", " # ", "#  ", "   "],
        "<": ["  #", " # ", "#  ", " # ", "  #", "   "],
        "(": [" #", "# ", "# ", "# ", "# ", " #"],
        ")": ["# ", " #", " #", " #", " #", "# "],
        " ": ["   ", "   ", "   ", "   ", "   ", "   "]
    ]

    // Giant chunky 10x16 digits for the Desk Clock
    private static let clockDigits: [Character: [String]] = [
        "0": [
            " ######## ",
            "##########",
            "##      ##",
            "##      ##",
            "##      ##",
            "##      ##",
            "##      ##",
            "##      ##",
            "##      ##",
            "##      ##",
            "##      ##",
            "##      ##",
            "##      ##",
            "##      ##",
            "##########",
            " ######## "
        ],
        "1": [
            "    ###   ",
            "   ####   ",
            "  #####   ",
            "    ###   ",
            "    ###   ",
            "    ###   ",
            "    ###   ",
            "    ###   ",
            "    ###   ",
            "    ###   ",
            "    ###   ",
            "    ###   ",
            "    ###   ",
            "    ###   ",
            " ######## ",
            " ######## "
        ],
        "2": [
            " ######## ",
            "##########",
            "##      ##",
            "        ##",
            "        ##",
            "        ##",
            "       ## ",
            " ######## ",
            "######### ",
            "##        ",
            "##        ",
            "##        ",
            "##        ",
            "##        ",
            "##########",
            "##########"
        ],
        "3": [
            " ######## ",
            "##########",
            "##      ##",
            "        ##",
            "        ##",
            "        ##",
            "   ###### ",
            "   ###### ",
            "        ##",
            "        ##",
            "        ##",
            "        ##",
            "        ##",
            "##      ##",
            "##########",
            " ######## "
        ],
        "4": [
            "##      ##",
            "##      ##",
            "##      ##",
            "##      ##",
            "##      ##",
            "##      ##",
            "##########",
            " #########",
            "        ##",
            "        ##",
            "        ##",
            "        ##",
            "        ##",
            "        ##",
            "        ##",
            "        ##"
        ],
        "5": [
            "##########",
            "##########",
            "##        ",
            "##        ",
            "##        ",
            "##        ",
            "######### ",
            "##########",
            "        ##",
            "        ##",
            "        ##",
            "        ##",
            "        ##",
            "##      ##",
            "##########",
            " ######## "
        ],
        "6": [
            " ######## ",
            "##########",
            "##      ##",
            "##        ",
            "##        ",
            "##        ",
            "######### ",
            "##########",
            "##      ##",
            "##      ##",
            "##      ##",
            "##      ##",
            "##      ##",
            "##      ##",
            "##########",
            " ######## "
        ],
        "7": [
            "##########",
            "##########",
            "##      ##",
            "        ##",
            "       ## ",
            "       ## ",
            "      ##  ",
            "      ##  ",
            "     ##   ",
            "     ##   ",
            "    ##    ",
            "    ##    ",
            "    ##    ",
            "    ##    ",
            "    ##    ",
            "    ##    "
        ],
        "8": [
            " ######## ",
            "##########",
            "##      ##",
            "##      ##",
            "##      ##",
            "##      ##",
            " ######## ",
            " ######## ",
            "##      ##",
            "##      ##",
            "##      ##",
            "##      ##",
            "##      ##",
            "##      ##",
            "##########",
            " ######## "
        ],
        "9": [
            " ######## ",
            "##########",
            "##      ##",
            "##      ##",
            "##      ##",
            "##      ##",
            "##########",
            " #########",
            "        ##",
            "        ##",
            "        ##",
            "        ##",
            "        ##",
            "##      ##",
            "##########",
            " ######## "
        ]
    ]

    static func measureWidth(_ text: String, compact: Bool = false) -> Int {
        let upper = text.uppercased()
        if upper.isEmpty { return 0 }
        var total = 0
        for ch in upper {
            let glyph = compact ? font3x5[ch] : font4x6[ch]
            let gw = glyph?.first?.count ?? 3
            total += gw + 1
        }
        return max(0, total - 1)
    }

    static func draw(_ text: String, into fb: inout LCDFramebuffer, x: Int, y: Int, value: UInt8 = 3, compact: Bool = false) {
        let folded = stripDiacritics(text.uppercased())
        var cursor = x
        for ch in folded {
            if let glyph = (compact ? font3x5[ch] : font4x6[ch]) ?? (compact ? font3x5[" "] : font4x6[" "]) {
                fb.drawBitmap(x: cursor, y: y, rows: glyph, value: value)
                cursor += (glyph.first?.count ?? 3) + 1
            }
        }
    }

    static func drawClockDigit(_ digit: Character, into fb: inout LCDFramebuffer, x: Int, y: Int, value: UInt8 = 3) {
        guard let glyph = clockDigits[digit] else { return }
        fb.drawBitmap(x: x, y: y, rows: glyph, value: value)
    }

    /// Simple fallback diacritics stripper for small 3x5/4x6 ASCII UI labels.
    static func stripDiacritics(_ input: String) -> String {
        let replaced = input
            .replacingOccurrences(of: "Đ", with: "D")
            .replacingOccurrences(of: "đ", with: "d")
        return replaced.folding(options: .diacriticInsensitive, locale: Locale(identifier: "en_US_POSIX"))
    }

    /// Rasterizes arbitrary Unicode text (including full Vietnamese diacritics!) into a 1-bit pixel matrix.
    static func rasterizeBanner(text: String, pixelHeight: Int = 26) -> (width: Int, height: Int, bits: [UInt8]) {
        let cleanText = text.isEmpty ? " " : text
        let fontSize = CGFloat(pixelHeight) * 0.72
        let font = UIFont.monospacedSystemFont(ofSize: fontSize, weight: .bold)
        let attrs: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: UIColor.white
        ]
        let size = (cleanText as NSString).size(withAttributes: attrs)
        let width = max(16, min(2048, Int(ceil(size.width)) + 6))
        let height = pixelHeight

        var rgba = [UInt8](repeating: 0, count: width * height * 4)
        let space = CGColorSpaceCreateDeviceRGB()
        let bitmapInfo = CGImageAlphaInfo.premultipliedLast.rawValue
        rgba.withUnsafeMutableBytes { rawBuffer in
            guard let baseAddress = rawBuffer.baseAddress,
                  let ctx = CGContext(
                    data: baseAddress,
                    width: width,
                    height: height,
                    bitsPerComponent: 8,
                    bytesPerRow: width * 4,
                    space: space,
                    bitmapInfo: bitmapInfo
                  ) else {
                return
            }
            ctx.setFillColor(UIColor.black.cgColor)
            ctx.fill(CGRect(x: 0, y: 0, width: width, height: height))

            ctx.setAllowsAntialiasing(false)
            ctx.setShouldSmoothFonts(false)

            UIGraphicsPushContext(ctx)
            // Flip so CoreText/UIKit draws upright in bitmap rows
            ctx.translateBy(x: 0, y: CGFloat(height))
            ctx.scaleBy(x: 1, y: -1)
            let drawY = (CGFloat(height) - size.height) * 0.52
            (cleanText as NSString).draw(at: CGPoint(x: 3, y: drawY), withAttributes: attrs)
            UIGraphicsPopContext()
        }

        var bits = [UInt8](repeating: 0, count: width * height)
        for i in 0..<(width * height) {
            let r = rgba[i * 4]
            bits[i] = r > 90 ? 3 : 0
        }
        return (width, height, bits)
    }
}
