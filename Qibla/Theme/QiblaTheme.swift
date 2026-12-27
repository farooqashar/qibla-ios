import SwiftUI

enum QiblaTheme {
    static func background(for scheme: ColorScheme) -> Color {
        scheme == .dark
            ? Color(red: 0.043, green: 0.075, blue: 0.067)
            : Color(red: 0.969, green: 0.961, blue: 0.941)
    }

    static func surface(for scheme: ColorScheme) -> Color {
        scheme == .dark
            ? Color(red: 0.086, green: 0.133, blue: 0.118)
            : Color.white
    }

    static func surfaceBorder(for scheme: ColorScheme) -> Color {
        scheme == .dark
            ? Color.white.opacity(0.09)
            : Color.black.opacity(0.07)
    }

    static func primaryAccent(for scheme: ColorScheme) -> Color {
        scheme == .dark
            ? Color(red: 0.25, green: 0.78, blue: 0.58)
            : Color(red: 0.086, green: 0.420, blue: 0.310)
    }

    static func gold(for scheme: ColorScheme) -> Color {
        scheme == .dark
            ? Color(red: 0.92, green: 0.76, blue: 0.40)
            : Color(red: 0.74, green: 0.55, blue: 0.18)
    }

    static func alignedGreen(for scheme: ColorScheme) -> Color {
        scheme == .dark
            ? Color(red: 0.18, green: 0.84, blue: 0.46)
            : Color(red: 0.086, green: 0.639, blue: 0.290)
    }

    static func dialFace(for scheme: ColorScheme) -> Color {
        scheme == .dark
            ? Color(red: 0.067, green: 0.110, blue: 0.098)
            : Color(red: 0.996, green: 0.992, blue: 0.980)
    }

    static func secondaryText(for scheme: ColorScheme) -> Color {
        scheme == .dark
            ? Color.white.opacity(0.65)
            : Color.black.opacity(0.55)
    }
}
