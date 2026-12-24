import SwiftUI
import UIKit

struct WorkoutEditor: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var workout: Workout
    private let image: UIImage?
    private let note: String?

    init(draft: Draft) {
        _workout = State(initialValue: draft.workout)
        image = draft.image
        note = draft.note
    }

    var body: some View {
        NavigationStack {
            Form {
                if let image {
                    Section {
                        Image(uiImage: image).resizable().scaledToFit().frame(maxHeight: 260)
                            .frame(maxWidth: .infinity)
                    }
                }
                Section {
                    TextField("Nombre", text: $workout.name)
                    Toggle("Modo competición", isOn: $workout.continuous).tint(Theme.toggle)
                } footer: {
                    VStack(alignment: .leading, spacing: 6) {
                        if let note { Text(note).foregroundStyle(Theme.warning) }
                        Text(workout.continuous
                             ? "Al marcar Hecho empieza ya la siguiente estación, salvo que haya descanso."
                             : "Tras cada Hecho se cuenta la transición hasta que pulses Empezar. Si hay descanso, lo siguiente empieza solo al acabar.")
                    }
                }

                ForEach($workout.blocks) { $block in
                    BlockSection(block: $block, division: store.settings.division) {
                        let id = block.id
                        workout.blocks.removeAll { $0.id == id }
                    }
                }

                Button("Añadir bloque", systemImage: "plus.square.on.square") {
                    workout.blocks.append(Block(stations: [Station(kind: .run)]))
                }
            }
            .cronoBackground()
            .keyboardDoneButton()
            .navigationTitle("Entreno")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancelar") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Guardar") {
                        store.save(workout)
                        dismiss()
                    }
                    .prominent()
                    .disabled(workout.steps.isEmpty)
                }
            }
        }
        .interactiveDismissDisabled()
    }
}

private struct BlockSection: View {
    @Binding var block: Block
    let division: Division?
    let onDelete: () -> Void

    var body: some View {
        Section {
            TextField("Título del bloque (opcional)", text: $block.name)
            BlockFormatFields(block: $block)
            ForEach($block.stations) { $station in
                NavigationLink { StationEditor(station: $station, division: division) } label: { StationRow(station: station) }
            }
            .onDelete { offsets in
                for i in offsets.sorted(by: >) { block.stations.remove(at: i) }
            }
            .onMove { block.stations.move(fromOffsets: $0, toOffset: $1) }
            Button("Añadir estación", systemImage: "plus") { block.stations.append(Station(kind: .run)) }
            Button("Eliminar bloque", systemImage: "trash", role: .destructive, action: onDelete)
        }
    }
}

/// Ajustes según el formato: solo salen los que hacen falta.
private struct BlockFormatFields: View {
    @Binding var block: Block

    var body: some View {
        Picker("Formato", selection: Binding(get: { block.format }, set: { change(to: $0) })) {
            ForEach(BlockFormat.allCases) { Text($0.displayName).tag($0) }
        }
        switch block.format {
        case .rounds:
            Stepper("Rondas: \(block.rounds)", value: $block.rounds, in: 1...50)
            Toggle("Time cap", isOn: Binding(get: { block.limitSeconds != nil }, set: { block.limitSeconds = $0 ? 1200 : nil })).tint(Theme.toggle)
            if block.limitSeconds != nil { time("Límite", $block.limitSeconds, 1200, in: 30...7200) }
        case .amrap:
            time("Duración", $block.limitSeconds, 600, in: 30...7200)
        case .emom:
            time("Cada", $block.workSeconds, 60, in: 15...900)
            Stepper("Intervalos: \(block.slotCount)", value: Binding(get: { block.slotCount },
                                                                     set: { block.limitSeconds = $0 * block.workLength }), in: 1...100)
            LabeledContent("Duración total", value: Format.duration(Double(block.slotCount * block.slotLength)))
            if block.stations.count > 1 { Toggle("Todos los ejercicios en cada intervalo", isOn: $block.allInEachInterval).tint(Theme.toggle) }
        case .intervals:
            time("Trabajo", $block.workSeconds, 20, in: 5...900)
            time("Descanso", $block.pauseSeconds, 10, in: 0...900)
            Stepper(block.stations.count > 1 ? "Vueltas: \(block.rounds)" : "Series: \(block.rounds)", value: $block.rounds, in: 1...50)
        }
        if block.format != .rounds { time("Descanso al terminar", $block.restAfterSeconds, 0, in: 0...1800) }
    }

    /// Cambia el intervalo de un EMOM sin cambiar cuántos hay.
    private func time(_ title: String, _ value: Binding<Int?>, _ standard: Int, in range: ClosedRange<Int>) -> some View {
        TimeField(title, seconds: Binding(get: { value.wrappedValue ?? standard }, set: { new in
            let slots = block.slotCount
            value.wrappedValue = new
            if block.format == .emom { block.limitSeconds = slots * block.workLength }
        }), in: range, emptyText: range.lowerBound == 0 ? "Sin descanso" : nil)
    }

    private func change(to format: BlockFormat) {
        guard format != block.format else { return }
        block.format = format
        block.limitSeconds = format == .amrap || format == .emom ? 600 : nil
        block.workSeconds = format == .emom ? 60 : format == .intervals ? 20 : nil
        block.pauseSeconds = format == .intervals ? 10 : nil
        if format == .intervals { block.rounds = max(1, 8 / max(1, block.stations.count)) }
        if format == .amrap || format == .emom { block.rounds = 1 }
    }
}

struct StationRow: View {
    let station: Station

    var body: some View {
        HStack {
            Image(systemName: station.kind.symbol).foregroundStyle(Theme.accent).frame(width: 30)
            VStack(alignment: .leading) {
                Text(station.title).font(Theme.semibold(21))
                Text(details).font(.subheadline).foregroundStyle(.secondary)
            }
        }
    }

    private var details: String {
        var parts = [station.targetText, station.notes ?? ""].filter { !$0.isEmpty }
        if let rest = station.restSeconds, rest > 0 { parts.append("descanso \(Format.duration(Double(rest)))") }
        return parts.isEmpty ? "Sin objetivo" : parts.joined(separator: " · ")
    }
}

struct StationEditor: View {
    @Binding var station: Station
    /// Para poner los pesos oficiales por defecto; en el historial no se usa.
    var division: Division?
    var showsRest = true

    var body: some View {
        Form {
            Section {
                Picker("Tipo", selection: Binding(get: { station.kind }, set: { station.change(to: $0, division: division) })) {
                    ForEach(StationKind.allCases) { Text($0.displayName).tag($0) }
                }
                LabeledContent("Nombre") {
                    TextField(station.kind.displayName, text: $station.name).multilineTextAlignment(.trailing)
                }
                if station.kind == .lunges {
                    Toggle("Con saco, como en Hyrox", isOn: Binding(get: { station.official == .sandbagLunges },
                                                                    set: { station.setSandbag($0, division: division) }))
                        .tint(Theme.toggle)
                }
            }
            Section("Objetivo") {
                field("Distancia (m)", value: $station.distanceMeters)
                field("Repeticiones", value: $station.reps)
                field("Peso (kg)", value: $station.weightKg)
                field("Calorías", value: $station.calories)
                time("Duración", $station.targetSeconds, in: 0...7200, emptyText: "–")
            }
            if showsRest {
                Section { time("Descanso después", $station.restSeconds, in: 0...3600, emptyText: "Sin descanso") }
            }
            Section("Notas") {
                TextField("Notas", text: Binding(get: { station.notes ?? "" },
                                                 set: { station.notes = $0.isEmpty ? nil : $0 }))
            }
        }
        .cronoBackground()
        .keyboardDoneButton()
        .navigationTitle(station.title)
        .navigationBarTitleDisplayMode(.inline)
    }

    private func time(_ title: String, _ value: Binding<Int?>, in range: ClosedRange<Int>, emptyText: String) -> some View {
        TimeField(title, seconds: Binding(get: { value.wrappedValue ?? 0 }, set: { value.wrappedValue = $0 > 0 ? $0 : nil }),
                  in: range, emptyText: emptyText)
    }

    private func field(_ title: String, value: Binding<Double?>) -> some View {
        LabeledContent(title) {
            TextField("–", value: value, format: .number).keyboardType(.decimalPad).multilineTextAlignment(.trailing)
        }
    }

    private func field(_ title: String, value: Binding<Int?>) -> some View {
        LabeledContent(title) {
            TextField("–", value: value, format: .number).keyboardType(.numberPad).multilineTextAlignment(.trailing)
        }
    }
}

extension View {
    /// Fondo oscuro de la app en listas y formularios.
    func cronoBackground() -> some View {
        scrollContentBackground(.hidden).background(Theme.background)
    }
}
