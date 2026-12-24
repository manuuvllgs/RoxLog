import Charts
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

    init(session: SessionResult) { _session = State(initialValue: session) }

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

                if session.heart.count > 1 {
                    HeartChart(session: session, maximum: maximum).frame(height: 150).padding(.top, 24)
                    ZoneLegend(durations: HeartZone.durations(session.heart, maximum: maximum), maximum: maximum).padding(.top, 10)
                    Text(zoneNote).font(.footnote).foregroundStyle(Theme.muted).padding(.top, 8)
                }

                StepColumns(name: Text("Estación"), time: Text("Tiempo"), pace: Text("Ritmo"), heart: Text("ppm"))
                    .font(.footnote).foregroundStyle(Theme.muted)
                    .padding(.top, 24).padding(.bottom, 8)

                ForEach($session.steps) { $step in
                    NavigationLink {
                        StationEditor(station: $step.station, showsRest: false, result: step,
                                      applyWeight: session.hasOtherWeights(than: step) ? { session.copyWeight(of: step) } : nil)
                    } label: {
                        StepRow(step: step)
                    }
                    .buttonStyle(.plain)
                }

                Text(session.steps.contains(where: \.isPartial)
                     ? "Toca las estaciones a medias y escribe hasta dónde llegaste: la puntuación se recalcula."
                     : "Toca una estación para corregir lo que hiciste. El ritmo se recalcula.")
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

    private var maximum: Int { store.settings.validMaximum ?? HeartZone.standardMaximum }

    private var zoneNote: String {
        let base = "Zonas con una máxima de \(maximum) ppm. Carreras sombreadas."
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
        }
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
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

private extension HeartZone {
    var color: Color {
        switch self {
        case .z1: Color(hex: 0x9A9A9A)
        case .z2: Color(hex: 0x4DA3FF)
        case .z3: Color(hex: 0x3DDC84)
        case .z4: Color(hex: 0xFF9500)
        case .z5: Color(hex: 0xFF3B30)
        }
    }
}

/// Color, pulsaciones y tiempo de cada zona.
private struct ZoneLegend: View {
    let durations: [HeartZone: TimeInterval]
    let maximum: Int

    var body: some View {
        HStack(alignment: .top, spacing: 6) {
            ForEach(HeartZone.allCases) { zone in
                VStack(alignment: .leading, spacing: 1) {
                    Rectangle().fill(zone.color).frame(height: 3).padding(.bottom, 3)
                    Text(zone.name).font(.footnote.weight(.semibold))
                    Text(Format.duration(durations[zone] ?? 0)).font(Theme.semibold(20)).monospacedDigit()
                    Text(range(zone)).font(.caption2).foregroundStyle(Theme.muted)
                }
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityElement(children: .combine)
            }
        }
    }

    private func range(_ zone: HeartZone) -> String {
        let from = Int(zone.lowerBound(maximum: maximum).rounded(.up))
        guard let next = HeartZone(rawValue: zone.rawValue + 1) else { return "\(from) o más" }
        let to = Int(next.lowerBound(maximum: maximum).rounded(.up)) - 1
        return zone == .z1 ? "hasta \(to)" : "\(from)–\(to)"
    }
}

/// Pulso durante la sesión, con el color de cada zona; los tramos sombreados son las carreras.
private struct HeartChart: View {
    let session: SessionResult
    let maximum: Int

    private var range: ClosedRange<Double> {
        let values = session.heart.map(\.bpm)
        return ((values.min() ?? 60) - 10)...((values.max() ?? 180) + 10)
    }

    private var runs: [StepResult] { session.steps.filter { $0.station.kind == .run } }

    private func minute(_ date: Date) -> Double { date.timeIntervalSince(session.start) / 60 }

    var body: some View {
        Chart {
            ForEach(runs) { step in
                RectangleMark(xStart: .value("Inicio", minute(step.start)), xEnd: .value("Fin", minute(step.end)))
                    .foregroundStyle(Theme.surface)
            }
            // Cada trozo es una serie aparte para que tenga su propio color.
            ForEach(HeartZone.segments(session.heart, maximum: maximum)) { segment in
                ForEach(segment.points, id: \.self) { sample in
                    LineMark(x: .value("Minuto", minute(sample.date)), y: .value("ppm", sample.bpm),
                             series: .value("Tramo", segment.id))
                        .foregroundStyle(segment.zone.color)
                        .lineStyle(StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))
                }
            }
        }
        .chartYScale(domain: range)
        .accessibilityLabel("Frecuencia cardíaca durante la sesión")
    }
}
