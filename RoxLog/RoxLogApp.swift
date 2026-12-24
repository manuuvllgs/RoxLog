import SwiftUI

@main
struct RoxLogApp: App {
    @State private var store = Store()

    init() { Theme.registerFonts() }

    var body: some Scene {
        WindowGroup {
            TabView {
                Tab("Entrenos", systemImage: "list.bullet.rectangle") { WorkoutsView() }
                Tab("Historial", systemImage: "chart.xyaxis.line") { HistoryView() }
                Tab("Ajustes", systemImage: "gearshape") { SettingsView() }
            }
            .overlay { LoadingScreen() }
            .environment(store)
            .tint(Theme.accent)
            .preferredColorScheme(.dark)
            .task { store.start() }
        }
    }
}
