import UIKit

/// Subtle Taptic Engine haptics tailored for iPhone 6s and newer iPhones.
enum Haptics {
    private static let light = UIImpactFeedbackGenerator(style: .light)
    private static let medium = UIImpactFeedbackGenerator(style: .medium)
    private static let notify = UINotificationFeedbackGenerator()

    static func prepare() {
        light.prepare()
        medium.prepare()
    }

    static func tap() {
        light.impactOccurred()
    }

    static func press() {
        medium.impactOccurred()
    }

    static func success() {
        notify.notificationOccurred(.success)
    }

    static func error() {
        notify.notificationOccurred(.error)
    }
}
