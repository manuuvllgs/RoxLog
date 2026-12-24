import SwiftUI

/// En vertical, los datos del entreno; deslizando a la derecha, los controles.
struct SessionView: View {
    @State private var page = 1

    var body: some View {
        TabView(selection: $page) {
            ControlsView(page: $page).tag(0)
            MetricsPages().tag(1)
        }
        .tabViewStyle(.page)
    }
}

/// Para añadir otra pantalla, basta con ponerla aquí. Los textos dejan 14 puntos a la derecha
/// para no quedar debajo de los puntos de página.
private struct MetricsPages: View {
    var body: some View {
        TabView {
            StationView()
            TotalView()
            SplitsView()
            RemainingView()
        }
        .tabViewStyle(.verticalPage)
    }
}

/// Todo el entreno: tiempo, calorías, pulso y carrera acumulados.
private struct TotalView: View {
    @Environment(WorkoutManager.self) private var manager

    var body: some View {
        if let engine = manager.engine {
            TimelineView(.periodic(from: engine.start, by: 1)) { timeline in
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text(engine.block.title.isEmpty ? "Total" : engine.block.title)
                            .foregroundStyle(Theme.muted).minimumScaleFactor(0.7)
                        Spacer()
                        Text("\(engine.results.count) hechas")
                    }
                    .font(.footnote.weight(.semibold))
                    .lineLimit(1)
                    .padding(.leading, 6).padding(.trailing, 14)

                    clock(max(0, timeline.date.timeIntervalSince(engine.start)))

                    HStack {
                        metric(manager.kilocalories.map { "\(Int($0.rounded()))" } ?? "–", "kcal")
                        metric(Format.distance((engine.runDistance + (manager.runMeters ?? 0)).rounded()), "carrera")
                    }
                    HStack {
                        metric(Format.bpm(manager.averageHeartRate), "ppm media")
                        metric(Format.bpm(manager.maxHeartRate), "ppm máx.")
                    }
                }
            }
        }
    }

    private func clock(_ elapsed: TimeInterval) -> some View {
        let text = Format.duration(elapsed.rounded(.down))
        return GeometryReader { proxy in
            Text(text)
                .font(Theme.digits(min(Theme.digitSize(for: text, width: proxy.size.width), proxy.size.height * 1.35)))
                .monospacedDigit()
                .foregroundStyle(Theme.accent)
                .lineLimit(1)
                .fixedSize()
                .position(x: proxy.size.width / 2, y: proxy.size.height / 2)
        }
    }

    private func metric(_ value: String, _ title: String) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(value).font(Theme.bold(28)).monospacedDigit().lineLimit(1).minimumScaleFactor(0.6)
            Text(title).font(.caption2).foregroundStyle(Theme.muted)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 6)
    }
}

/// Últimas estaciones hechas, la más reciente arriba.
private struct SplitsView: View {
    @Environment(WorkoutManager.self) private var manager

    var body: some View {
        if let engine = manager.engine {
            VStack(alignment: .leading, spacing: 5) {
                Text("Parciales")
                    .font(.footnote.weight(.semibold)).foregroundStyle(Theme.muted)
                if engine.results.isEmpty {
                    Text("Aquí verás el tiempo de cada estación cuando marques Hecho.")
                        .font(.footnote)
                }
                // Cuatro caben sin desplazar la lista.
                ForEach(Array(engine.results.suffix(4).reversed())) { result in
                    row(result, change: engine.change(for: result))
                }
                Spacer(minLength: 0)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.leading, 6).padding(.trailing, 14)
        }
    }

    private func row(_ result: StepResult, change: Int?) -> some View {
        VStack(spacing: 0) {
            HStack(alignment: .firstTextBaseline) {
                Text("\(result.station.title) \(result.roundLabel)")
                Spacer(minLength: 6)
                Text(Format.duration(result.duration)).monospacedDigit()
            }
            .font(Theme.semibold(20))
            HStack {
                Text(result.isPartial ? "A medias" : result.paceText ?? result.station.targetText).foregroundStyle(Theme.muted)
                Spacer(minLength: 6)
                if let change {
                    Text(describe(change)).foregroundStyle(change > 0 ? Theme.warning : Theme.accent)
                }
            }
            .font(.caption2)
        }
        .lineLimit(1)
        .minimumScaleFactor(0.7)
    }

    private func describe(_ change: Int) -> String {
        if change == 0 { return "igual" }
        return change > 0 ? "\(change) s más" : "\(-change) s menos"
    }
}

/// Todo lo que falta por hacer. Es la última pantalla porque la lista se desplaza.
private struct RemainingView: View {
    @Environment(WorkoutManager.self) private var manager

    var body: some View {
        if let engine = manager.engine {
            let remaining = engine.remaining
            ScrollView {
                VStack(alignment: .leading, spacing: 8) {
                    Text(remaining.isEmpty ? "Nada más después" : engine.block.format == .amrap ? "Resto de la ronda y después" : "Quedan \(remaining.count)")
                        .font(.footnote.weight(.semibold)).foregroundStyle(Theme.muted)
                    ForEach(remaining) { step in
                        VStack(alignment: .leading, spacing: 0) {
                            Text("\(step.station.title) \(step.roundLabel)")
                                .font(Theme.semibold(21))
                            Text([step.station.targetText, step.station.notes ?? ""].filter { !$0.isEmpty }.joined(separator: " · "))
                                .font(.caption).foregroundStyle(Theme.accent)
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.leading, 6).padding(.trailing, 14)
            }
        }
    }
}

private struct StationView: View {
    @Environment(WorkoutManager.self) private var manager
    @AppStorage("doblePellizco") private var doubleTap = false

    var body: some View {
        if let engine = manager.engine {
            TimelineView(.periodic(from: phaseStart(engine), by: 1)) { timeline in
                VStack(alignment: .leading, spacing: 3) {
                    header(engine)
                    switch engine.phase {
                    case .working(let since):
                        if engine.isHandsFree {
                            emom(engine, now: timeline.date)
                        } else {
                            working(engine, elapsed: max(0, timeline.date.timeIntervalSince(since)), now: timeline.date)
                        }
                    case .resting(let since):
                        resting(engine, elapsed: max(0, timeline.date.timeIntervalSince(since)), now: timeline.date)
                    case .finished:
                        EmptyView()
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }

    /// El reloj avanza alineado con el inicio de la estación, no con el del entreno.
    private func phaseStart(_ engine: SessionEngine) -> Date {
        switch engine.phase {
        case .working(let since), .resting(let since): since
        case .finished: engine.start
        }
    }

    private func header(_ engine: SessionEngine) -> some View {
        HStack {
            Text(engine.positionText).foregroundStyle(Theme.muted)
            Spacer()
            Text("\(Format.bpm(manager.heartRate)) ppm").monospacedDigit()
        }
        .font(.footnote.weight(.semibold))
        .padding(.leading, 6).padding(.trailing, 14)
    }

    /// EMOM: ejercicio que toca, cuenta atrás del intervalo y lo que viene después.
    @ViewBuilder
    private func emom(_ engine: SessionEngine, now: Date) -> some View {
        let stations = engine.currentStations
        ForEach(stations) { station in
            HStack(alignment: .firstTextBaseline) {
                Text(station.title)
                Spacer(minLength: 6)
                Text(station.targetText).foregroundStyle(Theme.accent)
            }
            .font(Theme.semibold(stations.count > 1 ? 21 : 28))
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            .padding(.leading, 4).padding(.trailing, 14)
        }

        clock(countdown(to: engine.nextDeadline ?? now, now: now), color: Theme.text)
        run(engine, now: now)

        // Si todos los intervalos son iguales no hace falta decir qué viene.
        if let next = engine.next {
            if stations.count == 1 && engine.block.stations.count > 1 || next.blockName != engine.block.name {
                VStack(spacing: 0) {
                    Text("Luego").font(.caption2).foregroundStyle(Theme.muted)
                    Text([next.station.title, next.station.targetText].filter { !$0.isEmpty }.joined(separator: " · "))
                        .font(Theme.semibold(21)).foregroundStyle(Theme.rest)
                        .lineLimit(1).minimumScaleFactor(0.6)
                }
                .frame(maxWidth: .infinity)
            }
        } else {
            caption("Último intervalo")
        }
    }

    @ViewBuilder
    private func working(_ engine: SessionEngine, elapsed: TimeInterval, now: Date) -> some View {
        let station = engine.current.station
        HStack(alignment: .firstTextBaseline) {
            Text(station.title)
            Spacer(minLength: 6)
            Text(station.targetText).foregroundStyle(Theme.accent)
        }
        .font(Theme.semibold(22))
        .lineLimit(1)
        .minimumScaleFactor(0.6)
        .padding(.leading, 4).padding(.trailing, 14)

        // AMRAP, EMOM y Tabata: cuenta atrás. El resto: lo que llevas en la estación.
        if engine.block.format != .rounds, let deadline = engine.nextDeadline {
            clock(countdown(to: deadline, now: now), color: Theme.text)
        } else {
            clock(Format.duration(elapsed.rounded(.down)), color: Theme.text)
        }
        run(engine, now: now)
        caption(workingCaption(engine, now: now))
        action("Hecho") { manager.markDone() }
    }

    /// En carrera: metros que mide el reloj y ritmo medio de esta serie.
    @ViewBuilder
    private func run(_ engine: SessionEngine, now: Date) -> some View {
        if let start = engine.runStart {
            let meters = manager.runMeters
            let pace = meters.flatMap { $0 >= Format.minimumPaceMeters ? now.timeIntervalSince(start) / $0 * 1000 : nil }
            HStack(alignment: .firstTextBaseline) {
                Text(meters.map { "≈ \(Format.distance($0.rounded()))" } ?? "– m")
                Spacer(minLength: 6)
                Text(pace.map { "\(Format.duration($0)) /km" } ?? "– /km").foregroundStyle(Theme.muted)
            }
            .font(Theme.semibold(24))
            .monospacedDigit()
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            .padding(.leading, 4).padding(.trailing, 14)
            .accessibilityElement(children: .combine)
        }
    }

    private func workingCaption(_ engine: SessionEngine, now: Date) -> String {
        if engine.block.format == .rounds, let limit = engine.limitDate {
            return "Time cap: quedan \(countdown(to: limit, now: now))"
        }
        return engine.current.station.notes ?? engine.next.map { "Luego: \($0.station.title)" } ?? "Última estación"
    }

    @ViewBuilder
    private func resting(_ engine: SessionEngine, elapsed: TimeInterval, now: Date) -> some View {
        let next = engine.current.station
        HStack(alignment: .firstTextBaseline) {
            Text(engine.blockStart == nil ? "Siguiente bloque" : engine.autoStart != nil ? "Descanso" : "Transición")
                .foregroundStyle(Theme.rest)
            Spacer(minLength: 6)
            // El tiempo del AMRAP o del time cap no se para en las transiciones.
            if let limit = engine.limitDate { Text("quedan \(countdown(to: limit, now: now))") }
        }
        .font(Theme.semibold(22))
        .lineLimit(1)
        .minimumScaleFactor(0.6)
        .padding(.leading, 4).padding(.trailing, 14)

        // Con descanso: cuenta atrás y empieza solo. Sin descanso: cuenta la transición hacia arriba.
        clock(engine.autoStart.map { countdown(to: $0, now: now) } ?? Format.duration(elapsed.rounded(.down)),
              color: Theme.rest)
        caption([engine.blockStart == nil ? engine.block.title : "", next.title, next.targetText]
            .filter { !$0.isEmpty }.joined(separator: " · "))

        if engine.canStartEarly {
            action(engine.autoStart == nil ? "Empezar" : "Empezar ya", isOutlined: true) { manager.startNext() }
        } else {
            Text("Empieza solo")
                .font(Theme.bold(21))
                .foregroundStyle(Theme.rest)
                .frame(maxWidth: .infinity)
                .frame(height: 46)
        }
    }

    /// Redondea hacia arriba para que el 0:00 coincida con el cambio.
    private func countdown(to date: Date, now: Date) -> String {
        Format.duration(max(0, date.timeIntervalSince(now)).rounded(.up))
    }

    private func clock(_ text: String, color: Color) -> some View {
        GeometryReader { proxy in
            Text(text)
                .font(Theme.digits(min(Theme.digitSize(for: text, width: proxy.size.width), proxy.size.height * 1.35)))
                .monospacedDigit()
                .foregroundStyle(color)
                .lineLimit(1)
                .fixedSize()
                .position(x: proxy.size.width / 2, y: proxy.size.height / 2)
        }
    }

    private func caption(_ text: String) -> some View {
        Text(text)
            .font(.caption2)
            .foregroundStyle(Theme.muted)
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .frame(maxWidth: .infinity)
    }

    private func action(_ title: String, isOutlined: Bool = false, perform: @escaping () -> Void) -> some View {
        Button(title, action: perform)
            .buttonStyle(CronoButtonStyle(isOutlined: isOutlined))
            .handGestureShortcut(.primaryAction, isEnabled: doubleTap)
    }
}

/// Botón grande a todo el ancho: relleno para Hecho, solo con borde para Empezar tras una estación.
struct CronoButtonStyle: ButtonStyle {
    var isOutlined = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(Theme.bold(21))
            .foregroundStyle(isOutlined ? Theme.accent : Theme.onAccent)
            .frame(maxWidth: .infinity)
            .frame(height: 46)
            .background(isOutlined ? Color.clear : Theme.accent, in: RoundedRectangle(cornerRadius: Theme.watchButtonRadius))
            .overlay { RoundedRectangle(cornerRadius: Theme.watchButtonRadius).inset(by: 1).stroke(Theme.accent, lineWidth: 2) }
            .opacity(configuration.isPressed ? 0.6 : 1)
    }
}

private struct ControlsView: View {
    @Binding var page: Int
    @Environment(WorkoutManager.self) private var manager
    @AppStorage("doblePellizco") private var doubleTap = false
    @State private var confirmStop = false

    var body: some View {
        List {
            Button {
                manager.undo()
                page = 1
            } label: {
                Label("Deshacer último Hecho", systemImage: "arrow.uturn.backward")
            }
            .disabled(manager.engine?.canUndo != true)

            Button(role: .destructive) {
                confirmStop = true
            } label: {
                Label("Terminar", systemImage: "stop.fill")
            }

            Toggle("Doble toque de dedos", isOn: $doubleTap).tint(Theme.toggle)

            Text("Corona y botón lateral a la vez: Hecho o Empezar.")
                .font(.caption2).foregroundStyle(Theme.muted)

            if let message = manager.healthMessage {
                Text(message).font(.caption2).foregroundStyle(Theme.warning)
            }
        }
        .confirmationDialog("¿Terminar el entreno?", isPresented: $confirmStop) {
            Button("Guardar") { manager.stopEarly() }
            Button("Descartar", role: .destructive) { manager.discard() }
            Button("Seguir", role: .cancel) {}
        } message: {
            Text("La estación a medias no se guarda.")
        }
    }
}

struct SummaryView: View {
    let result: SessionResult
    @Environment(WorkoutManager.self) private var manager
    @Environment(WatchStore.self) private var store

    var body: some View {
        List {
            Section(result.workoutName) {
                LabeledContent("Tiempo", value: Format.duration(result.duration))
                LabeledContent("FC media", value: Format.bpm(result.averageHeartRate))
                LabeledContent("FC máxima", value: Format.bpm(result.maxHeartRate))
                if let kcal = result.activeKilocalories {
                    LabeledContent("Calorías", value: "\(Int(kcal.rounded())) kcal")
                }
            }
            if !result.scoredBlocks.isEmpty {
                Section("Resultado") {
                    ForEach(result.scoredBlocks) { block in
                        LabeledContent(block.title.isEmpty ? "Bloque \(block.index + 1)" : block.title, value: block.score(result.steps))
                    }
                }
            }
            Section("Estaciones") {
                ForEach(result.steps) { step in
                    VStack(alignment: .leading) {
                        Text(step.station.title).font(Theme.semibold(19))
                        Text([Format.duration(step.duration), step.paceText ?? "", step.measuredMeters.map { "reloj \(Format.distance($0))" } ?? ""].filter { !$0.isEmpty }.joined(separator: " · "))
                            .font(.caption).foregroundStyle(.secondary)
                    }
                }
            }
            if let message = manager.healthMessage {
                Text(message).font(.caption2).foregroundStyle(Theme.warning)
            }
            Text(store.pendingSessions == 0 ? "Enviado al iPhone" : "Se enviará al iPhone en cuanto conecte")
                .font(.caption2).foregroundStyle(.secondary)
            Button("Listo") { manager.reset() }
        }
    }
}
