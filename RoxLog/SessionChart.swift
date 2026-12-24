import Charts
import SwiftUI

/// Lo que se destaca en la gráfica: una estación concreta o todas las veces que se hizo un ejercicio.
enum StepSelection: Equatable {
    case step(UUID)
    case exercise(String)

    func matches(_ step: StepResult) -> Bool {
        switch self {
        case .step(let id): step.id == id
        case .exercise(let title): step.station.title == title
        }
    }
}

/// Colores de los ejercicios. Evitan los de las zonas, que son los de la línea.
enum ExercisePalette {
    private static let hexes: [UInt32] = [0x00D5E0, 0xB57BFF, 0xFFD84D, 0xFF7AC0, 0xC8E645, 0xC99A6B, 0x7D88FF, 0xF2F2F2]

    /// Por orden de aparición; con más de ocho ejercicios se repiten.
    static func colors(for steps: [StepResult]) -> [String: Color] {
        var result: [String: Color] = [:]
        for step in steps where result[step.station.title] == nil {
            result[step.station.title] = Color(hex: hexes[result.count % hexes.count])
        }
        return result
    }
}

/// Ejercicios con su color. Al tocar uno se destacan todas sus rondas.
struct ExerciseLegend: View {
    let steps: [StepResult]
    let colors: [String: Color]
    let selection: StepSelection?
    let onSelect: (String) -> Void

    private var titles: [String] {
        var seen = Set<String>()
        return steps.map(\.station.title).filter { seen.insert($0).inserted }
    }

    var body: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 8) {
                ForEach(titles, id: \.self) { title in
                    let isOn = selection == .exercise(title)
                    Button { onSelect(title) } label: {
                        HStack(spacing: 6) {
                            Rectangle().fill(colors[title] ?? Theme.muted).frame(width: 10, height: 10)
                            Text(title).font(.footnote.weight(.semibold)).foregroundStyle(isOn ? Theme.onAccent : Theme.text)
                        }
                        .padding(.horizontal, 10)
                        .frame(height: 32)
                        .background(isOn ? Theme.accent : Theme.surface, in: RoundedRectangle(cornerRadius: Theme.cornerRadius))
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(isOn ? .isSelected : [])
                }
            }
        }
        .scrollIndicators(.hidden)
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
struct ZoneLegend: View {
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

/// Pulso durante la sesión. La línea lleva el color de cada zona; el fondo, el de cada ejercicio.
struct HeartChart: View {
    let session: SessionResult
    let maximum: Int
    let colors: [String: Color]
    let selection: StepSelection?
    @Binding var zoom: ChartZoom
    /// Se ha tocado una estación en la gráfica, o un hueco (nil).
    let onTap: (UUID?) -> Void
    /// Cómo estaba al empezar a pellizcar.
    @State private var pinchBase: ChartZoom?

    private struct Line: Identifiable {
        let id: String
        let isHighlighted: Bool
        let segment: HeartZone.Segment
    }

    /// Cada trozo de un color es una serie aparte.
    private var lines: [Line] {
        let chosen = session.steps.filter { selection?.matches($0) ?? false }.map { $0.start...max($0.start, $0.end) }
        return HeartPiece.split(session.heart, highlighting: chosen).enumerated().flatMap { i, piece in
            HeartZone.segments(piece.samples, maximum: maximum).map {
                Line(id: "\(i)-\($0.id)", isHighlighted: piece.isHighlighted, segment: $0)
            }
        }
    }

    private var range: ClosedRange<Double> {
        let values = session.heart.map(\.bpm)
        return ((values.min() ?? 60) - 18)...((values.max() ?? 180) + 8)
    }

    private var selectedStep: StepResult? {
        guard case .step(let id) = selection else { return nil }
        return session.steps.first { $0.id == id }
    }

    private func minute(_ date: Date) -> Double { date.timeIntervalSince(session.start) / 60 }

    private func shade(_ step: StepResult) -> Double {
        guard let selection else { return 0.2 }
        return selection.matches(step) ? 0.5 : 0.07
    }

    @ChartContentBuilder
    private var exerciseMarks: some ChartContent {
        ForEach(session.steps) { step in
            let color = colors[step.station.title] ?? Theme.muted
            RectangleMark(xStart: .value("Inicio", minute(step.start)), xEnd: .value("Fin", minute(step.end)))
                .foregroundStyle(color.opacity(shade(step)))
                .annotation(position: .overlay, alignment: .top) {
                    // El nombre solo sale si cabe, al acercar.
                    if selectedStep == nil, step.duration / 60 > zoom.length * 0.2 {
                        Text(step.station.title).font(.caption2.weight(.semibold)).foregroundStyle(Theme.text).lineLimit(1)
                    }
                }
            // Franja de color pleno abajo, para reconocer el ejercicio aunque el tramo sea corto.
            RectangleMark(xStart: .value("Inicio", minute(step.start)), xEnd: .value("Fin", minute(step.end)),
                          yStart: .value("ppm", range.lowerBound), yEnd: .value("ppm", range.lowerBound + 6))
                .foregroundStyle(color.opacity(selection.map { $0.matches(step) } ?? true ? 1 : 0.3))
        }
    }

    @ChartContentBuilder
    private var selectionLabel: some ChartContent {
        // Nombre de la estación elegida, sobre su tramo.
        if let step = selectedStep {
            RuleMark(x: .value("Elegida", (minute(step.start) + minute(step.end)) / 2))
                .foregroundStyle(Color.clear)
                .annotation(position: .top, overflowResolution: .init(x: .fit(to: .chart), y: .fit(to: .chart))) {
                    Text("\(step.station.title) \(step.roundLabel)")
                        .font(.footnote.weight(.bold))
                        .foregroundStyle(Theme.onAccent)
                        .lineLimit(1)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Theme.accent, in: RoundedRectangle(cornerRadius: Theme.cornerRadius))
                }
        }
    }

    @ChartContentBuilder
    private var heartLines: some ChartContent {
        ForEach(lines) { line in
            ForEach(line.segment.points, id: \.self) { sample in
                LineMark(x: .value("Minuto", minute(sample.date)), y: .value("ppm", sample.bpm),
                         series: .value("Tramo", line.id))
                    .foregroundStyle(line.segment.zone.color.opacity(line.isHighlighted ? 1 : 0.25))
                    .lineStyle(StrokeStyle(lineWidth: selection != nil && line.isHighlighted ? 4 : 2.5, lineCap: .round, lineJoin: .round))
            }
        }
    }

    var body: some View {
        Chart {
            exerciseMarks
            heartLines
            // La última, para que la línea no la tape.
            selectionLabel
        }
        .chartYScale(domain: range)
        .chartXScale(domain: 0...zoom.total)
        .chartXAxis {
            AxisMarks(values: .automatic(desiredCount: 5)) { mark in
                AxisGridLine().foregroundStyle(Theme.line)
                if let minutes = mark.as(Double.self) {
                    AxisValueLabel { Text(Format.duration(minutes * 60)) }
                }
            }
        }
        .chartScrollableAxes(.horizontal)
        .chartXVisibleDomain(length: zoom.length)
        .chartScrollPosition(x: Binding(get: { zoom.start }, set: { new in
            // Durante el pellizco manda el pellizco.
            if pinchBase == nil { zoom.move(to: new) }
        }))
        .simultaneousGesture(
            MagnifyGesture()
                .onChanged { value in
                    if pinchBase == nil { pinchBase = zoom }
                    zoom.scale(by: value.magnification, from: pinchBase, anchor: value.startAnchor.x)
                }
                .onEnded { _ in pinchBase = nil }
        )
        .chartGesture { proxy in
            SpatialTapGesture(count: 2)
                .onEnded { _ in
                    withAnimation(.easeOut(duration: 0.25)) {
                        if zoom.isZoomed { zoom.reset() } else { zoom.scale(by: 3) }
                    }
                }
                .exclusively(before: SpatialTapGesture().onEnded { tap in
                    guard let minute = proxy.value(atX: tap.location.x, as: Double.self) else { return }
                    onTap(session.step(atMinute: minute, tolerance: zoom.length * 0.03, selected: selectedStep?.id))
                })
        }
        .accessibilityLabel("Frecuencia cardíaca durante la sesión, con los ejercicios de fondo")
    }
}
