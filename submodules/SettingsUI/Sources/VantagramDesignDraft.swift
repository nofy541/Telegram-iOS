import Foundation

/// A preview edits a draft; leaving the screen never changes saved settings.
struct VantagramDesignDraft: Equatable {
    var avatarRadius: Double = 0.5
    var bubbleRadius: Double = -1.0
    var bubbleNoTails: Bool = false
    var interfaceFont: String = "default"
    var messageFont: String = "inherit"
    var listAvatarScale: Double = 1.0
    var listRowPadding: Double = 8.0

    init() {
    }

    init(defaults: UserDefaults) {
        func number(_ name: String, fallback: Double, range: ClosedRange<Double>) -> Double {
            guard let value = defaults.object(forKey: "vantagram.design." + name) as? Double, value.isFinite else {
                return fallback
            }
            return min(range.upperBound, max(range.lowerBound, value))
        }
        self.avatarRadius = number("avatarRadius", fallback: 0.5, range: 0.0 ... 0.5)
        self.bubbleRadius = number("bubbleRadius", fallback: -1.0, range: -1.0 ... 22.0)
        self.bubbleNoTails = defaults.bool(forKey: "vantagram.design.bubbleNoTails")
        let fonts = ["default", "rounded", "serif", "monospaced"]
        if let font = defaults.string(forKey: "vantagram.ui.fontDesign"), fonts.contains(font) {
            self.interfaceFont = font
        }
        if let font = defaults.string(forKey: "vantagram.design.messageFont"), (fonts + ["inherit"]).contains(font) {
            self.messageFont = font
        }
        self.listAvatarScale = number("listAvatarScale", fallback: 1.0, range: 0.5 ... 1.0)
        self.listRowPadding = number("listRowPadding", fallback: 8.0, range: 2.0 ... 14.0)
    }

    func save(defaults: UserDefaults) {
        defaults.set(self.avatarRadius, forKey: "vantagram.design.avatarRadius")
        defaults.set(self.bubbleRadius, forKey: "vantagram.design.bubbleRadius")
        defaults.set(self.bubbleNoTails, forKey: "vantagram.design.bubbleNoTails")
        defaults.set(self.interfaceFont, forKey: "vantagram.ui.fontDesign")
        defaults.set(self.messageFont, forKey: "vantagram.design.messageFont")
        defaults.set(self.listAvatarScale, forKey: "vantagram.design.listAvatarScale")
        defaults.set(self.listRowPadding, forKey: "vantagram.design.listRowPadding")
    }
}
