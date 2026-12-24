import SwiftUI

/// Casilla de número que guarda según se escribe, sin esperar a cerrar el teclado. Vacía es "sin dato".
struct NumberField: View {
    @Binding var value: Double?
    var allowsDecimals = true
    var focusesOnAppear = false
    @State private var text = ""
    @FocusState private var isFocused: Bool

    var body: some View {
        TextField("–", text: $text)
            .keyboardType(allowsDecimals ? .decimalPad : .numberPad)
            .multilineTextAlignment(.trailing)
            .monospacedDigit()
            .focused($isFocused)
            .onAppear {
                text = shown
                if focusesOnAppear { isFocused = true }
            }
            .onChange(of: text) { _, new in
                guard isFocused else { return }
                let number = Self.number(from: new)
                if number != value { value = number }
            }
            // Cambios que no vienen del teclado, como el peso por defecto.
            .onChange(of: value) { _, _ in if !isFocused { text = shown } }
            .onChange(of: isFocused) { _, focused in if !focused { text = shown } }
    }

    private var shown: String { value.map(Format.number) ?? "" }

    /// Admite coma o punto. Cero o algo que no es un número cuenta como vacío.
    static func number(from text: String) -> Double? {
        let clean = text.trimmingCharacters(in: .whitespaces).replacingOccurrences(of: ",", with: ".")
        guard let number = Double(clean), number > 0, number < 100_000 else { return nil }
        return number
    }
}
