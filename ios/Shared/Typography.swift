import CoreText
import SwiftUI

/// The two self-hosted families of Quaderno (Bricolage Grotesque, Caveat), instanced per weight
/// from the PWA's variable woff2 files (iOS cannot load woff2). Body and UI text is the
/// Cartoleria family's `sans`, the system font: use `appText(_:_:relativeTo:)`.
enum AppFont {
    /// Registers the bundled fonts once at launch (no Info.plist UIAppFonts needed).
    static func register() {
        guard let urls = Bundle.main.urls(forResourcesWithExtension: "ttf", subdirectory: nil) else { return }
        CTFontManagerRegisterFontURLs(urls as CFArray, .process, true, nil)
    }

    enum Weight { case regular, medium, semibold, bold, extrabold }

    /// Bricolage Grotesque: titles, days, big numbers. 600–800, never below 20pt.
    static func display(_ size: CGFloat, _ weight: Weight = .extrabold, relativeTo style: Font.TextStyle = .title2) -> Font {
        let name = switch weight {
        case .regular, .medium, .semibold: "LSBricolage-SemiBold"
        case .bold: "LSBricolage-Bold"
        case .extrabold: "LSBricolage-ExtraBold"
        }
        return .custom(name, size: size, relativeTo: style)
    }


    /// Caveat: ONLY the handwritten note on an item and the week label.
    static func hand(_ size: CGFloat, _ weight: Weight = .medium, relativeTo style: Font.TextStyle = .body) -> Font {
        .custom(weight == .medium || weight == .regular ? "LSCaveat-Medium" : "LSCaveat-SemiBold", size: size, relativeTo: style)
    }
}

/// The family's text font: SF Pro at a design size that follows Dynamic Type like the text
/// style it stands for (`@ScaledMetric`, so it updates live when the reader changes text size).
private struct ScaledSystemFont: ViewModifier {
    @ScaledMetric private var size: CGFloat
    private let weight: Font.Weight

    init(size: CGFloat, weight: Font.Weight, relativeTo style: Font.TextStyle) {
        _size = ScaledMetric(wrappedValue: size, relativeTo: style)
        self.weight = weight
    }

    func body(content: Content) -> some View {
        content.font(.system(size: size, weight: weight))
    }
}

extension AppFont.Weight {
    var system: Font.Weight {
        switch self {
        case .regular: .regular
        case .medium: .medium
        case .semibold: .semibold
        case .bold: .bold
        case .extrabold: .heavy
        }
    }
}

extension View {
    /// Body and UI text in the Cartoleria `sans` (system font), scaling with Dynamic Type.
    func appText(_ size: CGFloat = 17, _ weight: AppFont.Weight = .regular, relativeTo style: Font.TextStyle = .body) -> some View {
        modifier(ScaledSystemFont(size: size, weight: weight.system, relativeTo: style))
    }

    /// Uppercase section label: 12–13pt, bold, wide tracking, secondary ink.
    func sectionLabelStyle(_ palette: Palette, size: CGFloat = 12, tracking: CGFloat = 0.12) -> some View {
        self.appText(size, .bold, relativeTo: .caption)
            .textCase(.uppercase)
            .tracking(size * tracking)
            .foregroundStyle(palette.textSecondary)
    }
}
