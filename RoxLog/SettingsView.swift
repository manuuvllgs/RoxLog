import SwiftUI

/// Lo que se elige en Ajustes. Sin sexo elegido no se ponen pesos.
struct AppSettings: Codable, Equatable {
    var sex: Division.Sex?
    var level: Division.Level = .open

    var division: Division? { sex.map { Division(sex: $0, level: level) } }
}

struct SettingsView: View {
    @Environment(Store.self) private var store

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    ScreenHeader(title: "Ajustes", detail: "Tu categoría")

                    ChoiceButtons(title: "Sexo", options: [("Hombre", Division.Sex.men), ("Mujer", .women)],
                                  selection: store.settings.sex) { sex in
                        // Tocar el elegido lo quita.
                        store.settings.sex = store.settings.sex == sex ? nil : sex
                    }
                    ChoiceButtons(title: "Categoría", options: [("Open", Division.Level.open), ("Pro", .pro)],
                                  selection: store.settings.level) { store.settings.level = $0 }

                    if let division = store.settings.division {
                        weights(division)
                        note("En los entrenos nuevos, las pruebas de Hyrox sin peso escrito tendrán estos. El resto de ejercicios se queda sin peso. En los trineos, el peso incluye el propio trineo.")
                    } else {
                        note("Elige hombre o mujer para que las pruebas de Hyrox salgan con su peso oficial.")
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 24)
            }
            .backdrop(.settings)
            .navigationTitle("")
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    private func weights(_ division: Division) -> some View {
        VStack(spacing: 0) {
            ForEach(OfficialStation.allCases) { station in
                if station != OfficialStation.allCases.first {
                    Rectangle().fill(Theme.line).frame(height: 1)
                }
                HStack {
                    Text(station.name)
                    Spacer()
                    Text(station.text(division)).monospacedDigit().foregroundStyle(Theme.accent)
                }
                .font(Theme.semibold(22))
                .padding(.vertical, 9)
                .accessibilityElement(children: .combine)
            }
        }
        .foregroundStyle(Theme.text)
        .card(showsBar: true)
    }

    private func note(_ text: String) -> some View {
        Text(text).font(.footnote).foregroundStyle(Theme.muted).card()
    }
}
