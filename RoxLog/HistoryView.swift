import SwiftUI

struct HistoryView: View {
    @Environment(Store.self) private var store
    @State private var path: [UUID] = []

    var body: some View {
        NavigationStack(path: $path) {
            List {
                ScreenHeader(title: "Historial", detail: store.sessions.count == 1 ? "1 sesión" : "\(store.sessions.count) sesiones")
                    .bareRow()
                ForEach(store.sessions) { session in
                    Button { path.append(session.id) } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(session.workoutName).font(Theme.semibold(24))
                            Text(session.start.formatted(date: .abbreviated, time: .shortened))
                                .font(.subheadline).foregroundStyle(Theme.muted)
                            Text("\(Format.duration(session.duration)) · \(Format.bpm(session.averageHeartRate)) ppm de media")
                                .font(.subheadline).foregroundStyle(Theme.muted)
                        }
                        .card(showsBar: true)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
                .onDelete { offsets in
                    for id in offsets.map({ store.sessions[$0].id }) { store.deleteSession(id: id) }
                }
                .bareRow()
            }
            .listStyle(.plain)
            .backdrop(.history)
            .overlay {
                if store.sessions.isEmpty {
                    ContentUnavailableView("Sin sesiones", systemImage: "applewatch",
                                           description: Text("Aquí aparecerán los entrenos que hagas con el reloj."))
                        .panel()
                }
            }
            .navigationTitle("")
            .navigationBarTitleDisplayMode(.inline)
            .navigationDestination(for: UUID.self) { id in
                if let session = store.sessions.first(where: { $0.id == id }) { SessionDetailView(session: session) }
            }
        }
    }
}

struct SessionDetailView: View {
    @Environment(Store.self) private var store
    @State private var session: SessionResult
    @State private var selection: StepSelection?
    @State private var zoom: ChartZoom

    init(session: SessionResult) {
        _session = State(initialValue: session)
        _zoom = State(initialValue: ChartZoom(total: session.duration / 60))
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                Text(session.start.formatted(date: .abbreviated, time: .shortened))
                    .font(.subheadline).foregroundStyle(Theme.muted)
                Text(session.workoutName).font(Theme.bold(36, relativeTo: .largeTitle))

                summary.padding(.top, 12)

                if !session.scoredBlocks.isEmpty {
                    VStack(alignment: .leading, spacing: 10) {
                        ForEach(session.scoredBlocks) { block in
                            VStack(alignment: .leading, spacing: 0) {
                                Text(block.title.isEmpty ? "Bloque \(block.index + 1)" : block.title)
                                    .font(.footnote).foregroundStyle(Theme.muted)
                                Text(block.score(session.steps)).font(Theme.semibold(28))
                            }
                        }
                    }
                    .padding(.top, 20)
                }

                chartSection

                if session.heart.count > 1 {
                    ZoneLegend(durations: HeartZone.durations(session.heart, maximum: maximum), maximum: maximum).padding(.top, 14)
                    Text(zoneNote).font(.footnote).foregroundStyle(Theme.muted).padding(.top, 8)
                }

                StepColumns(name: Text("Estación"), time: Text("Tiempo"), pace: Text("Ritmo"), heart: Text("ppm"))
                    .font(.footnote).foregroundStyle(Theme.muted)
                    .padding(.top, 24).padding(.bottom, 8)

                ForEach(session.steps) { step in
                    Button { select(.step(step.id)) } label: {
                        StepRow(step: step, color: colors[step.station.title] ?? Theme.muted, isSelected: isSelected(step))
                    }
                    .buttonStyle(.plain)
                    if selection == .step(step.id) { editButton(step) }
                }

                Text(session.steps.contains(where: \.isPartial)
                     ? "Toca una estación para destacarla en la gráfica de arriba, y Editar para corregirla. En las que quedaron a medias, escribe hasta dónde llegaste."
                     : "Toca una estación para destacarla en la gráfica de arriba, y Editar para corregir lo que hiciste.")
                    .font(.footnote).foregroundStyle(Theme.muted).padding(.top, 16)
            }
            .padding(.horizontal, 22)
            .padding(.bottom, 32)
        }
        .foregroundStyle(Theme.text)
        .background(Theme.background)
        .navigationBarTitleDisplayMode(.inline)
        .onChange(of: session) { _, new in store.update(new) }
    }

    /// Un color por ejercicio, siempre en el mismo orden.
    private var colors: [String: Color] { ExercisePalette.colors(for: session.steps) }

    private func isSelected(_ step: StepResult) -> Bool { selection?.matches(step) ?? false }

    /// Tocar lo que ya está elegido lo quita.
    private func select(_ new: StepSelection) {
        withAnimation(.easeOut(duration: 0.2)) {
            selection = selection == new ? nil : new
            // Con zoom, la gráfica se mueve hasta lo elegido.
            if zoom.isZoomed, let selectedRange { zoom.reveal(selectedRange) }
        }
    }

    /// Minutos entre el principio y el final de lo elegido.
    private var selectedRange: ClosedRange<Double>? {
        let steps = session.steps.filter { isSelected($0) }
        guard let first = steps.map(\.start).min(), let last = steps.map(\.end).max(), first <= last else { return nil }
        return first.timeIntervalSince(session.start) / 60...last.timeIntervalSince(session.start) / 60
    }

    /// La primera vez va a lo elegido, si lo hay; después acerca poco a poco.
    private func zoomIn() {
        withAnimation(.easeOut(duration: 0.25)) {
            if !zoom.isZoomed, let selectedRange { zoom.fit(selectedRange) } else { zoom.scale(by: 2) }
        }
    }

    private func zoomOut() { withAnimation(.easeOut(duration: 0.25)) { zoom.scale(by: 0.5) } }

    private var zoomButtons: some View {
        HStack(spacing: 8) {
            zoomButton("minus.magnifyingglass", "Alejar", isEnabled: zoom.isZoomed, action: zoomOut)
            zoomButton("plus.magnifyingglass", "Acercar", isEnabled: zoom.canZoomIn, action: zoomIn)
        }
    }

    private func zoomButton(_ symbol: String, _ title: String, isEnabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .foregroundStyle(isEnabled ? Theme.text : Theme.line)
                .frame(width: 40, height: 32)
                .overlay { RoundedRectangle(cornerRadius: Theme.cornerRadius).stroke(Theme.line, lineWidth: 1) }
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!isEnabled)
        .accessibilityLabel(title)
    }

    private var chartSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            if session.heart.count > 1 {
                HeartChart(session: session, maximum: maximum, colors: colors, selection: selection, zoom: $zoom) { id in
                    withAnimation(.easeOut(duration: 0.2)) { selection = id.map(StepSelection.step) }
                }
                .frame(height: 165)
            }
            HStack(spacing: 8) {
                if session.heart.count > 1 { zoomButtons }
                ExerciseLegend(steps: session.steps, colors: colors, selection: selection) { select(.exercise($0)) }
            }
            selectionLine.frame(minHeight: 36)
        }
        .padding(.top, 24)
    }

    /// Sale debajo de la estación elegida, que es donde se está mirando.
    @ViewBuilder
    private func editButton(_ step: StepResult) -> some View {
        if let i = session.steps.firstIndex(where: { $0.id == step.id }) {
            NavigationLink {
                StationEditor(station: $session.steps[i].station, showsRest: false, result: step,
                              applyWeight: session.hasOtherWeights(than: step) ? { session.copyWeight(of: step) } : nil)
            } label: {
                Label("Editar", systemImage: "pencil")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(Theme.onAccent)
                    .frame(maxWidth: .infinity)
                    .frame(height: 40)
                    .background(Theme.accent, in: RoundedRectangle(cornerRadius: Theme.cornerRadius))
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .padding(.top, 6)
            .padding(.bottom, 10)
        }
    }

    /// Lo elegido, con sus datos.
    @ViewBuilder
    private var selectionLine: some View {
        switch selection {
        case .step(let id):
            if let i = session.steps.firstIndex(where: { $0.id == id }) {
                let step = session.steps[i]
                selectionText("\(step.station.title) \(step.roundLabel)", steps: [step])
            }
        case .exercise(let title):
            let steps = session.steps.filter { $0.station.title == title }
            selectionText(steps.count == 1 ? title : "\(title) × \(steps.count)", steps: steps)
        case nil:
            Text("Toca la gráfica para ver qué ejercicio es. Pellizca para acercar y desliza para moverte.").font(.footnote).foregroundStyle(Theme.muted)
        }
    }

    private func selectionText(_ title: String, steps: [StepResult]) -> some View {
        let averages = steps.compactMap(\.averageHeartRate)
        let average = averages.isEmpty ? nil : averages.reduce(0, +) / Double(averages.count)
        let duration = steps.map(\.duration).reduce(0, +)
        return VStack(alignment: .leading, spacing: 0) {
            Text(title).font(Theme.semibold(20))
            Text("\(steps.count == 1 && !steps[0].distanceText.isEmpty ? steps[0].distanceText + " · " : "")\(Format.duration(duration)) · media \(Format.bpm(average)) · máx. \(Format.bpm(steps.compactMap(\.maxHeartRate).max())) ppm")
                .font(.caption).foregroundStyle(Theme.muted)
        }
        .lineLimit(1)
        .minimumScaleFactor(0.7)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var maximum: Int { store.settings.validMaximum ?? HeartZone.standardMaximum }

    private var zoneNote: String {
        let base = "Zonas con una máxima de \(maximum) ppm."
        if let top = session.maxHeartRate, Int(top.rounded()) > maximum {
            return "\(base) Aquí llegaste a \(Format.bpm(top)): revisa tu máxima en Ajustes."
        }
        return store.settings.validMaximum == nil ? "\(base) Pon la tuya en Ajustes." : base
    }

    private var summary: some View {
        HStack(alignment: .center) {
            Text(Format.duration(session.duration))
                .font(Theme.bold(88, relativeTo: .largeTitle)).monospacedDigit()
                .foregroundStyle(Theme.accent)
                .lineLimit(1).minimumScaleFactor(0.5)
            Spacer(minLength: 12)
            VStack(alignment: .trailing, spacing: 4) {
                stat("Media", "\(Format.bpm(session.averageHeartRate)) ppm")
                stat("Máxima", "\(Format.bpm(session.maxHeartRate)) ppm")
                if let kcal = session.activeKilocalories { stat("Activas", "\(Int(kcal.rounded())) kcal") }
                if session.runDistance > 0 { stat("Carrera", Format.distance(session.runDistance)) }
                if let measured = session.measuredRunDistance { stat("Reloj", Format.distance(measured)) }
            }
            .fixedSize()
        }
    }

    private func stat(_ title: String, _ value: String) -> some View {
        HStack(spacing: 8) {
            Text(title).foregroundStyle(Theme.muted)
            Text(value).fontWeight(.semibold).monospacedDigit()
        }
        .font(.subheadline)
    }
}

/// Columnas comunes a la cabecera y a cada estación.
private struct StepColumns<Name: View, Time: View, Pace: View, Heart: View>: View {
    let name: Name
    let time: Time
    let pace: Pace
    let heart: Heart

    var body: some View {
        HStack(spacing: 10) {
            name.frame(maxWidth: .infinity, alignment: .leading)
            time.frame(width: 64, alignment: .trailing)
            pace.frame(width: 78, alignment: .trailing)
            heart.frame(width: 54, alignment: .trailing)
        }
    }
}

private struct StepRow: View {
    let step: StepResult
    let color: Color
    let isSelected: Bool

    private var subtitle: String {
        [step.roundLabel, step.isPartial ? "a medias" : "", step.distanceText]
            .filter { !$0.isEmpty }.joined(separator: " · ")
    }

    var body: some View {
        VStack(spacing: 0) {
            Rectangle().fill(Theme.line).frame(height: 1)
            StepColumns(
                name: cell(step.station.title, subtitle, alignment: .leading),
                time: cell(Format.duration(step.duration), step.restAfter.map { "+\(Format.duration($0))" }),
                pace: Text(step.paceText ?? "").foregroundStyle(Theme.accent),
                heart: cell(Format.bpm(step.averageHeartRate), step.maxHeartRate.map { "máx. \(Format.bpm($0))" }))
                .font(Theme.semibold(23)).monospacedDigit()
                .minimumScaleFactor(0.6)
                .padding(.vertical, 9)
                .padding(.leading, 11)
                .overlay(alignment: .leading) { Rectangle().fill(color).frame(width: 4).padding(.vertical, 9) }
                .background(isSelected ? color.opacity(0.22) : Color.clear)
        }
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private func cell(_ value: String, _ detail: String?, alignment: HorizontalAlignment = .trailing) -> some View {
        VStack(alignment: alignment, spacing: 0) {
            Text(value).lineLimit(alignment == .leading ? 2 : 1)
            if let detail, !detail.isEmpty {
                Text(detail).font(.caption).foregroundStyle(Theme.muted).lineLimit(alignment == .leading ? 2 : 1)
            }
        }
    }
}
