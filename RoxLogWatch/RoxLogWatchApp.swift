import SwiftUI

@main
struct RoxLogWatchApp: App {
    @State private var store = WatchStore()
    @State private var manager = WorkoutManager()

    init() { Theme.registerFonts() }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(store)
                .environment(manager)
                .tint(Theme.accent)
                .task {
                    store.start()
                    await manager.requestAuthorization()
                }
        }
    }
}

struct RootView: View {
    @Environment(WorkoutManager.self) private var manager

    var body: some View {
        switch manager.state {
        case .idle: WorkoutListView()
        case .active: SessionView()
        case .saving: ProgressView("Guardando…")
        case .done(let result): SummaryView(result: result)
        }
    }
}
