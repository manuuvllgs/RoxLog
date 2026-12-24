import SwiftUI

/// Lo que se elige en Ajustes.
struct AppSettings: Codable, Equatable {
    var sex: Division.Sex?
    var level: Division.Level = .open
    /// Usar el perfil propio en vez de los pesos oficiales.
    var usesCustom = false
    /// Kg por ejercicio del perfil propio.
    var customWeights: [String: Double] = [:]
    /// Ejercicios añadidos al perfil, además de las pruebas de Hyrox.
    var customExercises: [String] = []
    /// Pulsaciones máximas, para las zonas. Puede estar a medio escribir: para calcular, `validMaximum`.
    var maxHeartRate: Int?

    var validMaximum: Int? { maxHeartRate.flatMap { (100...240).contains($0) ? $0 : nil } }

    /// Nil si aún no se ha elegido nada: entonces no se ponen pesos.
    var weights: DefaultWeights? {
        if usesCustom { return .custom(customWeights) }
        return sex.map { .official(Division(sex: $0, level: level)) }
    }

    /// La primera vez, el perfil parte de los pesos oficiales que hubiera elegidos.
    mutating func startCustom() {
        if customWeights.isEmpty, customExercises.isEmpty, let weights {
            for station in OfficialStation.allCases { customWeights[station.name] = weights.kilograms(for: station.name) }
        }
        usesCustom = true
    }

    mutating func add(_ exercise: String) {
        if !customExercises.contains(exercise) { customExercises.append(exercise) }
    }

    mutating func remove(_ exercise: String) {
        customExercises.removeAll { $0 == exercise }
        customWeights[exercise] = nil
    }
}

extension AppSettings {
    /// Lee también los ajustes guardados por versiones anteriores.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.init()
        sex = try c.decodeIfPresent(Division.Sex.self, forKey: .sex)
        level = try c.decodeIfPresent(Division.Level.self, forKey: .level) ?? .open
        usesCustom = try c.decodeIfPresent(Bool.self, forKey: .usesCustom) ?? false
        // Si un ejercicio ha cambiado de nombre en el diccionario, se pasa al nuevo.
        let weights = try c.decodeIfPresent([String: Double].self, forKey: .customWeights) ?? [:]
        customWeights = Dictionary(weights.map { (ExerciseDictionary.weightKey($0.key), $0.value) }, uniquingKeysWith: { first, _ in first })
        maxHeartRate = try c.decodeIfPresent(Int.self, forKey: .maxHeartRate)
        for name in try c.decodeIfPresent([String].self, forKey: .customExercises) ?? [] { add(ExerciseDictionary.weightKey(name)) }
    }
}

struct SettingsView: View {
    private enum Choice { case open, pro, custom }

    @Environment(Store.self) private var store
    @State private var isAdding = false

    private var choice: Choice {
        store.settings.usesCustom ? .custom : store.settings.level == .open ? .open : .pro
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    ScreenHeader(title: "Ajustes", detail: "Pesos y pulso")

                    ChoiceButtons(title: "Categoría", options: [("Open", Choice.open), ("Pro", .pro), ("Personalizado", .custom)],
                                  selection: choice, onSelect: select)

                    if store.settings.usesCustom {
                        customWeights
                        Button("Añadir ejercicio", systemImage: "plus") { isAdding = true }
                            .font(.body.weight(.bold))
                        note("Toca un peso para cambiarlo. Se pondrá solo cuando ese ejercicio salga en un entreno sin peso escrito, y ahí podrás modificarlo. Vacío es sin peso. En farmers, pon el de cada pesa.")
                    } else {
                        ChoiceButtons(title: "Sexo", options: [("Hombre", Division.Sex.men), ("Mujer", .women)],
                                      selection: store.settings.sex) { sex in
                            // Tocar el elegido lo quita.
                            store.settings.sex = store.settings.sex == sex ? nil : sex
                        }
                        if let weights = store.settings.weights {
                            officialWeights(weights)
                            note("En los entrenos nuevos, las pruebas de Hyrox sin peso escrito tendrán estos. El resto de ejercicios se queda sin peso. En los trineos, el peso incluye el propio trineo.")
                        } else {
                            note("Elige hombre o mujer para que las pruebas de Hyrox salgan con su peso oficial.")
                        }
                    }

                    heartRate
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 24)
            }
            .backdrop(.settings)
            .keyboardDoneButton()
            .navigationTitle("")
            .navigationBarTitleDisplayMode(.inline)
        }
        .sheet(isPresented: $isAdding) {
            ExercisePicker(weights: store.settings.customWeights) { exercise, kilograms in
                store.settings.add(exercise)
                store.settings.customWeights[exercise] = kilograms
            }
        }
    }

    private var heartRate: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Pulso").font(.subheadline).foregroundStyle(Theme.text)
            HStack(spacing: 8) {
                Text("Frecuencia máxima")
                Spacer()
                NumberField(value: Binding(get: { store.settings.maxHeartRate.map(Double.init) },
                                           set: { store.settings.maxHeartRate = $0.map { Int($0) } }), allowsDecimals: false)
                    .frame(width: 72, height: 36)
                    .padding(.horizontal, 8)
                    .background(Theme.line, in: RoundedRectangle(cornerRadius: Theme.cornerRadius))
                    .accessibilityLabel("Frecuencia máxima en pulsaciones por minuto")
                Text("ppm").foregroundStyle(Theme.muted)
            }
            .font(Theme.semibold(22))
            .foregroundStyle(Theme.text)
            .card(showsBar: true)
            note("Decide las zonas de color de la gráfica. Si no la sabes, 220 menos tu edad es una aproximación. Vacío, se usan \(HeartZone.standardMaximum).")
        }
    }

    private func select(_ choice: Choice) {
        switch choice {
        case .custom: store.settings.startCustom()
        case .open, .pro:
            store.settings.usesCustom = false
            store.settings.level = choice == .open ? .open : .pro
        }
    }

    private func officialWeights(_ weights: DefaultWeights) -> some View {
        rows(OfficialStation.allCases.map(\.name)) { exercise in
            Text(weights.note(for: exercise) ?? weights.kilograms(for: exercise).map(Format.weight) ?? "")
                .monospacedDigit().foregroundStyle(Theme.accent)
        }
    }

    private var customWeights: some View {
        rows(OfficialStation.allCases.map(\.name) + store.settings.customExercises) { exercise in
            HStack(spacing: 8) {
                NumberField(value: kilograms(exercise))
                    .frame(width: 72, height: 36)
                    .padding(.horizontal, 8)
                    .background(Theme.line, in: RoundedRectangle(cornerRadius: Theme.cornerRadius))
                    .accessibilityLabel("Peso de \(exercise) en kilos")
                Text("kg").foregroundStyle(Theme.muted)
                if store.settings.customExercises.contains(exercise) {
                    Button { store.settings.remove(exercise) } label: {
                        Image(systemName: "minus.circle.fill").foregroundStyle(Theme.muted)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Quitar \(exercise)")
                }
            }
        }
    }

    private func kilograms(_ exercise: String) -> Binding<Double?> {
        Binding(get: { store.settings.customWeights[exercise] }, set: { new in
            store.settings.customWeights[exercise] = new.flatMap { $0 > 0 ? min($0, 999) : nil }
        })
    }

    private func rows<Trailing: View>(_ exercises: [String], @ViewBuilder trailing: @escaping (String) -> Trailing) -> some View {
        VStack(spacing: 0) {
            ForEach(exercises, id: \.self) { exercise in
                if exercise != exercises.first {
                    Rectangle().fill(Theme.line).frame(height: 1)
                }
                HStack {
                    Text(exercise)
                    Spacer()
                    trailing(exercise)
                }
                .font(Theme.semibold(22))
                .padding(.vertical, 9)
            }
        }
        .foregroundStyle(Theme.text)
        .card(showsBar: true)
    }

    private func note(_ text: String) -> some View {
        Text(text).font(.footnote).foregroundStyle(Theme.muted).card()
    }
}

/// Añadir un ejercicio al perfil: se elige de la lista, con su material y su peso.
private struct ExercisePicker: View {
    let weights: [String: Double]
    let onAdd: (String, Double?) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var query = ""

    private var results: [LoadedExercise] { LoadedExercise.search(query) }

    var body: some View {
        NavigationStack {
            List {
                ForEach(results) { exercise in
                    NavigationLink(exercise.name) {
                        AddWeightView(exercise: exercise, material: exercise.material(in: query), weights: weights) { key, kilograms in
                            onAdd(key, kilograms)
                            dismiss()
                        }
                    }
                }
            }
            .cronoBackground()
            .overlay {
                if results.isEmpty {
                    ContentUnavailableView("No está en la lista", systemImage: "magnifyingglass",
                                           description: Text("Su peso se puede poner dentro de cada entreno."))
                }
            }
            .searchable(text: $query, prompt: "Buscar ejercicio")
            .navigationTitle("Añadir ejercicio")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancelar") { dismiss() } }
            }
        }
    }
}

private struct AddWeightView: View {
    let exercise: LoadedExercise
    let weights: [String: Double]
    let onAdd: (String, Double?) -> Void
    @State private var material: String?
    @State private var kilograms: Double?

    init(exercise: LoadedExercise, material: String?, weights: [String: Double], onAdd: @escaping (String, Double?) -> Void) {
        self.exercise = exercise
        self.weights = weights
        self.onAdd = onAdd
        _material = State(initialValue: material)
        _kilograms = State(initialValue: weights[exercise.key(material: material)])
    }

    var body: some View {
        Form {
            if !exercise.materials.isEmpty {
                Section {
                    Picker("Material", selection: $material) {
                        Text("Normal").tag(String?.none)
                        ForEach(exercise.materials, id: \.self) { Text($0.prefix(1).uppercased() + $0.dropFirst()).tag(String?.some($0)) }
                    }
                } footer: {
                    Text("Normal es cuando en el entreno no pone material, o pone barra.")
                }
            }
            Section {
                LabeledContent("Peso por defecto (kg)") { NumberField(value: $kilograms, focusesOnAppear: true) }
            }
        }
        .cronoBackground()
        .keyboardDoneButton()
        .navigationTitle(exercise.name)
        .navigationBarTitleDisplayMode(.inline)
        .onChange(of: material) { _, new in
            // Si ese material ya tenía peso, se parte de él.
            if let saved = weights[exercise.key(material: new)] { kilograms = saved }
        }
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Añadir") { onAdd(exercise.key(material: material), kilograms) }.prominent().disabled(kilograms == nil)
            }
        }
    }
}
