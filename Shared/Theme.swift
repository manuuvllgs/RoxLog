import SwiftUI
#if canImport(CoreText)
import CoreText
#endif

/// Estilo "Crono". Para personalizar la app, cambia los valores de aquí.
enum Theme {
    // Colores
    static let accent = Color(hex: 0xE6FF3A)
    static let rest = Color(hex: 0x8FB4FF)
    static let onAccent = Color(hex: 0x0B0B0B)
    static let background = Color(hex: 0x0B0C0D)
    static let surface = Color(hex: 0x1D2023)
    static let line = Color(hex: 0x2B2F33)
    static let muted = Color(hex: 0xB4B7BA)
    static let text = Color(hex: 0xF4F4F2)
    static let warning = Color(hex: 0xFFB454)

    // Reloj
    /// Tamaño máximo del cronómetro; se reduce solo si el tiempo tiene más cifras.
    static let watchDigits: CGFloat = 97
    static let watchButtonRadius: CGFloat = 24

    // Letra
    static func bold(_ size: CGFloat, relativeTo style: Font.TextStyle = .title) -> Font {
        .custom("BarlowCondensed-Bold", size: size, relativeTo: style)
    }

    static func semibold(_ size: CGFloat, relativeTo style: Font.TextStyle = .title3) -> Font {
        .custom("BarlowCondensed-SemiBold", size: size, relativeTo: style)
    }

    /// Tamaño fijo, para el cronómetro del reloj.
    static func digits(_ size: CGFloat) -> Font { .custom("BarlowCondensed-Bold", fixedSize: size) }

    /// Tamaño del cronómetro para que `text` quepa en `width`.
    static func digitSize(for text: String, width: CGFloat) -> CGFloat {
        let ems = text.reduce(CGFloat(0)) { $0 + ($1 == ":" ? 0.28 : 0.47) }
        return ems > 0 ? min(watchDigits, width / ems) : watchDigits
    }

    /// Hay que llamarlo al abrir la app, antes de mostrar nada.
    static func registerFonts() {
        #if canImport(CoreText)
        for name in ["BarlowCondensed-Bold", "BarlowCondensed-SemiBold"] {
            guard let url = Bundle.main.url(forResource: name, withExtension: "ttf") else { continue }
            CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
        }
        #endif
    }
}

extension Color {
    nonisolated init(hex: UInt32) {
        self.init(red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255)
    }
}
