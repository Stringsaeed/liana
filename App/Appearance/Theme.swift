import SwiftUI

/// The app's colors: warm graphite neutrals, with one blue kept for focus, switches and lit keys.
/// Shares its palette with Kudzu.
extension Color {
    static let page = Color(light: 0xFFFFFF, dark: 0x0C0A09)
    static let ink = Color(light: 0x0C0A09, dark: 0xFAFAF9)
    static let inkMuted = Color(light: 0x79716B, dark: 0xA6A09B)
    static let inkFaint = Color(light: 0x948E89, dark: 0x807974)

    static let surface = Color(light: 0xFFFFFF, dark: 0x1C1917)
    static let surfaceRaised = Color(light: 0xFFFFFF, dark: 0x23201E)
    static let sidebar = Color(light: 0xFAFAF9, dark: 0x1C1917)
    static let hairline = Color(light: 0x0C0A09, dark: 0xFFFFFF).opacity(0.08)

    static let iris = Color(light: 0x1447E6, dark: 0x2B7FFF)
    static let irisInk = Color(light: 0x1447E6, dark: 0x8EC5FF)
    static let irisSoft = Color(light: 0x1447E6, dark: 0x2B7FFF).opacity(0.16)
    static let onIris = Color(rgb: 0xEFF6FF)
    static let primaryFill = Color(light: 0x1447E6, dark: 0x193CB8)

    static let vine = Color(light: 0x1447E6, dark: 0x5B8CFF)
    static let vinePole = Color(light: 0xB7C6F5, dark: 0x3D4F86)

    static let success = Color(light: 0x009956, dark: 0x54CC8E)
    static let warning = Color(light: 0xB36B00, dark: 0xEEB154)
    static let danger = Color(light: 0xE7000B, dark: 0xFF6467)

    init(rgb: UInt32) {
        self.init(nsColor: NSColor(rgb: rgb))
    }

    init(light: UInt32, dark: UInt32) {
        self.init(nsColor: NSColor(name: nil) { appearance in
            NSColor(rgb: appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua ? dark : light)
        })
    }
}

private extension NSColor {
    convenience init(rgb: UInt32) {
        self.init(
            srgbRed: CGFloat(rgb >> 16 & 0xFF) / 255,
            green: CGFloat(rgb >> 8 & 0xFF) / 255,
            blue: CGFloat(rgb & 0xFF) / 255,
            alpha: 1
        )
    }
}

extension Font {
    /// For addresses and other things that are matched letter by letter.
    @MainActor
    static func mono(_ size: CGFloat) -> Font {
        guard let descriptor = paperMono else { return .system(size: size, design: .monospaced) }
        return Font(CTFontCreateWithFontDescriptor(descriptor, size, nil))
    }

    /// Read straight from the app, so it works without installing the font.
    @MainActor
    private static let paperMono: CTFontDescriptor? = {
        guard let url = Bundle.main.url(forResource: "PaperMono", withExtension: "ttf"),
              let descriptors = CTFontManagerCreateFontDescriptorsFromURL(url as CFURL) as? [CTFontDescriptor]
        else { return nil }
        // Slightly heavier than regular, which looks thin at small sizes.
        let weight = [kCTFontVariationAttribute: [0x7767_6874: 500]] as CFDictionary
        return descriptors.first.map { CTFontDescriptorCreateCopyWithAttributes($0, weight) }
    }()
}

enum Motion {
    /// Things that travel, such as a selection moving to the next row.
    @MainActor static var slide: Animation? {
        NSWorkspace.shared.accessibilityDisplayShouldReduceMotion ? nil : .snappy(duration: 0.18)
    }
}
