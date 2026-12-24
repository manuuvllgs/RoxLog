import SwiftUI

/// Piezas con el estilo del centro: títulos gruesos y tarjetas rectas con una barra blanca.

struct ScreenHeader: View {
    let title: String
    let detail: String

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title).font(.largeTitle.weight(.heavy)).tracking(-1.2)
            Text(detail).font(.title2).tracking(-0.6)
        }
        .foregroundStyle(Theme.text)
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

extension View {
    func card(showsBar: Bool = false) -> some View {
        frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 16)
            .padding(.vertical, 13)
            .background(Theme.surface.opacity(0.94))
            .overlay(alignment: .leading) {
                if showsBar { Rectangle().fill(Theme.accent).frame(width: 3) }
            }
            .clipShape(RoundedRectangle(cornerRadius: Theme.cornerRadius))
            .overlay { RoundedRectangle(cornerRadius: Theme.cornerRadius).stroke(Theme.line, lineWidth: 1) }
    }

    /// Botón principal de una barra: blanco con letra negra.
    func prominent() -> some View {
        buttonStyle(.borderedProminent).tint(Theme.accent).foregroundStyle(Theme.onAccent)
    }

    /// Fila de lista sin adornos del sistema: el aspecto lo pone `card`.
    func bareRow() -> some View {
        listRowInsets(EdgeInsets(top: 4, leading: 20, bottom: 4, trailing: 20))
            .listRowSeparator(.hidden)
            .listRowBackground(Color.clear)
    }
}

/// Opciones en botones: la elegida, en blanco; las demás, solo con borde.
struct ChoiceButtons<Value: Hashable>: View {
    let title: String
    let options: [(name: String, value: Value)]
    let selection: Value?
    let onSelect: (Value) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(.subheadline).foregroundStyle(Theme.text)
            HStack(spacing: 10) {
                ForEach(options, id: \.value) { option in
                    let isOn = option.value == selection
                    Button { onSelect(option.value) } label: {
                        Text(option.name)
                            .font(.body.weight(.bold)).lineLimit(1).minimumScaleFactor(0.7).padding(.horizontal, 6)
                            .foregroundStyle(isOn ? Theme.onAccent : Theme.text)
                            .frame(maxWidth: .infinity, minHeight: 48)
                            .background(isOn ? Theme.accent : Theme.surface)
                            .clipShape(RoundedRectangle(cornerRadius: Theme.cornerRadius))
                            .overlay {
                                RoundedRectangle(cornerRadius: Theme.cornerRadius).stroke(isOn ? Theme.accent : Theme.muted, lineWidth: 1)
                            }
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(isOn ? .isSelected : [])
                }
            }
        }
    }
}
