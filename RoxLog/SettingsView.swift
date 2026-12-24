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
        @Bindable var store = store
        NavigationStack {
            Form {
                Section {
                    Picker("Sexo", selection: $store.settings.sex) {
                        Text("Sin elegir").tag(Division.Sex?.none)
                        Text("Hombre").tag(Division.Sex?.some(.men))
                        Text("Mujer").tag(Division.Sex?.some(.women))
                    }
                    Picker("Categoría", selection: $store.settings.level) {
                        Text("Open").tag(Division.Level.open)
                        Text("Pro").tag(Division.Level.pro)
                    }
                } header: {
                    Text("Tu categoría")
                } footer: {
                    Text("En los entrenos nuevos, las pruebas de Hyrox que no lleven peso escrito tendrán el oficial. Los demás ejercicios se quedan sin peso.")
                }
                .listRowBackground(CardBackground())

                if let division = store.settings.division {
                    Section {
                        ForEach(OfficialStation.allCases) { station in
                            LabeledContent(station.name, value: station.text(division))
                        }
                    } header: {
                        Text("Pesos por defecto")
                    } footer: {
                        Text("En los trineos, el peso incluye el propio trineo.")
                    }
                    .listRowBackground(CardBackground())
                }
            }
            .backdrop(.settings)
            .navigationTitle("Ajustes")
        }
    }
}
