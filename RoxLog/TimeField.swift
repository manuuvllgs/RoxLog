import Combine
import SwiftUI
import UIKit

/// Cuentas de un tiempo separado en horas, minutos y segundos.
enum TimeEntry {
    enum Part: Hashable, CaseIterable {
        case hours, minutes, seconds

        var size: Int { self == .hours ? 3600 : self == .minutes ? 60 : 1 }
        var unit: String { self == .hours ? "h" : self == .minutes ? "min" : "s" }
        var spokenName: String { self == .hours ? "Horas" : self == .minutes ? "Minutos" : "Segundos" }
    }

    static func value(of part: Part, in total: Int) -> Int {
        part == .hours ? total / 3600 : total / part.size % 60
    }

    /// Cambia una parte y respeta las demás. Escribir 90 en segundos suma 1:30.
    static func replacing(_ part: Part, with new: Int, in total: Int) -> Int {
        total - value(of: part, in: total) * part.size + new * part.size
    }

    static func clamp(_ total: Int, to range: ClosedRange<Int>) -> Int {
        min(max(total, range.lowerBound), range.upperBound)
    }

    /// Deja solo cifras, tres como mucho.
    static func digits(_ text: String) -> String {
        String(text.filter { "0123456789".contains($0) }.prefix(3))
    }
}

/// Fila con un tiempo. Al tocarla se abren las ruedas, como en el Temporizador del iPhone;
/// el botón del teclado permite escribirlo.
struct TimeField: View {
    private let title: String
    private let range: ClosedRange<Int>
    private let emptyText: String?
    @Binding private var seconds: Int
    @State private var isOpen = false
    @State private var isTyping = false

    /// `emptyText` es lo que se lee cuando el tiempo es cero.
    init(_ title: String, seconds: Binding<Int>, in range: ClosedRange<Int>, emptyText: String? = nil) {
        self.title = title
        self.range = range
        self.emptyText = emptyText
        _seconds = seconds
    }

    var body: some View {
        Button {
            isOpen.toggle()
            isTyping = false
        } label: {
            HStack {
                Text(title).foregroundStyle(Theme.text)
                Spacer()
                Text(shownValue).monospacedDigit().foregroundStyle(isOpen ? Theme.accent : Theme.muted)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)

        if isOpen {
            VStack(spacing: 8) {
                if isTyping {
                    TimeTyping(seconds: $seconds, range: range, parts: parts)
                } else {
                    TimeWheels(seconds: $seconds, range: range, parts: parts)
                }
                Button(isTyping ? "Usar las ruedas" : "Escribir con el teclado",
                       systemImage: isTyping ? "dial.low" : "keyboard") { isTyping.toggle() }
                    .buttonStyle(.borderless)
                    .tint(Theme.accent)
            }
            .frame(maxWidth: .infinity)
        }
    }

    private var shownValue: String {
        if seconds == 0, let emptyText { return emptyText }
        return Format.duration(Double(seconds))
    }

    /// Las horas solo salen si el tiempo puede llegar a una.
    private var parts: [TimeEntry.Part] {
        range.upperBound >= 3600 ? [.hours, .minutes, .seconds] : [.minutes, .seconds]
    }
}

private struct TimeWheels: View {
    @Binding var seconds: Int
    let range: ClosedRange<Int>
    let parts: [TimeEntry.Part]
    /// Lo que marcan las ruedas; si se sale de los límites, vuelven solas al más cercano.
    @State private var shown: Int

    init(seconds: Binding<Int>, range: ClosedRange<Int>, parts: [TimeEntry.Part]) {
        _seconds = seconds
        self.range = range
        self.parts = parts
        _shown = State(initialValue: seconds.wrappedValue)
    }

    var body: some View {
        HStack(spacing: 0) {
            ForEach(parts, id: \.self) { part in
                HStack(spacing: 2) {
                    Picker(part.spokenName, selection: Binding(
                        get: { TimeEntry.value(of: part, in: shown) },
                        set: { shown = TimeEntry.replacing(part, with: $0, in: shown) }
                    )) {
                        ForEach(Array(0...last(part)), id: \.self) { Text("\($0)").tag($0) }
                    }
                    .pickerStyle(.wheel)
                    .labelsHidden()
                    Text(part.unit).foregroundStyle(Theme.muted)
                }
            }
        }
        .frame(height: 160)
        .onChange(of: shown) { _, new in
            let valid = TimeEntry.clamp(new, to: range)
            seconds = valid
            if valid != new { shown = valid }
        }
    }

    private func last(_ part: TimeEntry.Part) -> Int {
        part == parts.first ? range.upperBound / part.size : 59
    }
}

private struct TimeTyping: View {
    @Binding var seconds: Int
    let range: ClosedRange<Int>
    let parts: [TimeEntry.Part]
    @FocusState private var focus: TimeEntry.Part?
    @State private var draft = ""
    /// Tiempo que había al entrar en la casilla.
    @State private var base = 0

    var body: some View {
        HStack(spacing: 10) {
            ForEach(parts, id: \.self) { part in
                HStack(spacing: 4) {
                    // Al entrar, la casilla se vacía y el valor anterior queda en gris: basta con teclear.
                    TextField("\(TimeEntry.value(of: part, in: focus == part ? base : seconds))", text: text(part))
                        .keyboardType(.numberPad)
                        .multilineTextAlignment(.center)
                        .monospacedDigit()
                        .focused($focus, equals: part)
                        .frame(width: 58, height: 44)
                        .background(Theme.line, in: RoundedRectangle(cornerRadius: 10))
                        .accessibilityLabel(part.spokenName)
                    Text(part.unit).foregroundStyle(Theme.muted)
                }
            }
        }
        .onChange(of: focus) { _, _ in
            draft = ""
            base = seconds
        }
        .onAppear {
            base = seconds
            focus = .minutes
        }
    }

    private func text(_ part: TimeEntry.Part) -> Binding<String> {
        Binding(get: {
            focus == part ? draft : "\(TimeEntry.value(of: part, in: seconds))"
        }, set: { new in
            guard focus == part, new != draft else { return }
            draft = TimeEntry.digits(new)
            let total = Int(draft).map { TimeEntry.replacing(part, with: $0, in: base) } ?? base
            seconds = TimeEntry.clamp(total, to: range)
        })
    }
}

extension View {
    /// Para cerrar el teclado, porque el numérico no trae tecla: botón "Listo" justo encima, o deslizar la pantalla.
    func keyboardDoneButton() -> some View { modifier(KeyboardDoneBar()) }
}

/// Barra propia en vez de la del sistema (`placement: .keyboard`), que en algunas pantallas no aparece.
private struct KeyboardDoneBar: ViewModifier {
    @State private var isKeyboardShown = false

    func body(content: Content) -> some View {
        content
            .scrollDismissesKeyboard(.immediately)
            .safeAreaInset(edge: .bottom, spacing: 0) {
                if isKeyboardShown {
                    HStack {
                        Spacer()
                        Button("Listo") {
                            UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
                        }
                        .prominent()
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(.regularMaterial)
                }
            }
            .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillShowNotification)) { _ in
                isKeyboardShown = true
            }
            .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillHideNotification)) { _ in
                isKeyboardShown = false
            }
    }
}
