import SwiftUI

struct WorkoutListView: View {
    @Environment(WatchStore.self) private var store

    var body: some View {
        NavigationStack {
            List {
                ForEach(store.workouts) { workout in
                    NavigationLink(value: workout) {
                        VStack(alignment: .leading) {
                            Text(workout.name).font(Theme.semibold(21)).lineLimit(2)
                            Text(workout.summary).font(.caption2).foregroundStyle(.secondary)
                        }
                    }
                }
                if store.pendingSessions > 0 {
                    Label("\(store.pendingSessions) por enviar al iPhone", systemImage: "iphone.and.arrow.forward")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
            .overlay {
                if store.workouts.isEmpty {
                    ContentUnavailableView("Sin entrenos", systemImage: "iphone",
                                           description: Text("Crea uno en RoxLog en el iPhone."))
                }
            }
            .navigationTitle("RoxLog")
            .navigationDestination(for: Workout.self) { WorkoutPreviewView(workout: $0) }
        }
    }
}

struct WorkoutPreviewView: View {
    let workout: Workout
    @Environment(WorkoutManager.self) private var manager
    @State private var isStarting = false

    var body: some View {
        List {
            Button("Empezar") {
                isStarting = true
                Task {
                    await manager.start(workout)
                    isStarting = false
                }
            }
            .buttonStyle(CronoButtonStyle(color: Theme.accent))
            .listRowBackground(Color.clear)
            .disabled(isStarting || workout.steps.isEmpty)

            ForEach(workout.blocks) { block in
                Section {
                    ForEach(block.stations) { station in
                        VStack(alignment: .leading) {
                            Text(station.title).font(Theme.semibold(19))
                            if !station.targetText.isEmpty {
                                Text(station.targetText).font(.caption).foregroundStyle(.secondary)
                            }
                        }
                    }
                } header: {
                    Text(block.title)
                }
            }
        }
        .navigationTitle(workout.name)
    }
}
