import SwiftUI
#if canImport(CoreText)
import CoreText
#endif

/// Estilo "Crono" en blanco y negro. Para personalizar la app, cambia los valores de aquí.
enum Theme {
    // Colores
    static let accent = Color(hex: 0xFFFFFF)
    /// Descanso y transición: gris, para distinguirlos del trabajo.
    static let rest = Color(hex: 0xA6A6A6)
    static let onAccent = Color(hex: 0x141414)
    static let background = Color(hex: 0x101010)
    static let surface = Color(hex: 0x1A1A1A)
    static let line = Color(hex: 0x3C3C3C)
    static let muted = Color(hex: 0xC4C4C4)
    static let text = Color(hex: 0xEEEEEE)
    static let warning = Color(hex: 0xFFFFFF)
    /// Interruptores encendidos: en blanco no se vería el botón, que también es blanco.
    static let toggle = Color(hex: 0x7A7A7A)

    /// Esquinas de tarjetas y botones del iPhone.
    static let cornerRadius: CGFloat = 4

    // Reloj
    /// Tamaño máximo del cronómetro; se reduce solo si el tiempo tiene más cifras.
    static let watchDigits: CGFloat = 97
    static let watchButtonRadius: CGFloat = 8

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
