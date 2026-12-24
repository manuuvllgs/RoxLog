import PhotosUI
import SwiftUI
import UIKit

/// Entreno abierto en el editor, con su foto si viene de una.
struct Draft: Identifiable {
    let id = UUID()
    var workout: Workout
    var image: UIImage?
    var note: String?
}

struct WorkoutsView: View {
    @Environment(Store.self) private var store
    @State private var draft: Draft?
    @State private var showPhotos = false
    @State private var showCamera = false
    @State private var showText = false
    @State private var photoItem: PhotosPickerItem?
    @State private var isReading = false
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            List {
                ScreenHeader(title: "Entrenos", detail: store.workouts.count == 1 ? "1 guardado" : "\(store.workouts.count) guardados")
                    .bareRow()
                ForEach(store.workouts) { workout in
                    Button { draft = Draft(workout: workout) } label: { WorkoutRow(workout: workout) }
                        .buttonStyle(.plain)
                }
                .onDelete { store.deleteWorkouts(at: $0) }
                .bareRow()
            }
            .listStyle(.plain)
            .backdrop(.workouts)
            .overlay { emptyOrReading }
            .navigationTitle("")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .primaryAction) { addMenu.disabled(isReading) }
            }
        }
        .photosPicker(isPresented: $showPhotos, selection: $photoItem, matching: .images)
        .onChange(of: photoItem) { _, item in
            guard let item else { return }
            photoItem = nil
            Task { await load(item) }
        }
        .fullScreenCover(isPresented: $showCamera) {
            CameraView { image in Task { await read(image) } }.ignoresSafeArea()
        }
        .sheet(isPresented: $showText) {
            PasteTextView { draft = Draft(workout: $0.withOfficialWeights(store.settings.division), note: "Revísalo antes de guardar.") }
        }
        .sheet(item: $draft) { WorkoutEditor(draft: $0) }
        .alert("No se ha podido leer", isPresented: Binding(get: { errorMessage != nil }, set: { if !$0 { errorMessage = nil } })) {
            Button("Vale", role: .cancel) {}
        } message: {
            Text(errorMessage ?? "")
        }
    }

    @ViewBuilder
    private var emptyOrReading: some View {
        if isReading {
            ZStack {
                Backdrop(place: .loading)
                ProgressView("Leyendo el entreno…")
                    .padding(24)
                    .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
            }
        } else if store.workouts.isEmpty {
            ContentUnavailableView("Aún no hay entrenos", systemImage: "camera",
                                   description: Text("Pulsa + y haz una foto a la pizarra."))
                .panel()
        }
    }

    private var addMenu: some View {
        Menu {
            if UIImagePickerController.isSourceTypeAvailable(.camera) {
                Button("Hacer foto", systemImage: "camera") { showCamera = true }
            }
            Button("Elegir foto", systemImage: "photo") { showPhotos = true }
            Button("Pegar texto", systemImage: "doc.on.clipboard") { showText = true }
            Divider()
            Button("Crear a mano", systemImage: "square.and.pencil") {
                draft = Draft(workout: Workout(name: "Nuevo entreno", blocks: [Block(stations: [Station(kind: .run)])]))
            }
            Button("Simulacro Hyrox", systemImage: "flag.checkered") { draft = Draft(workout: .hyroxSimulation().withOfficialWeights(store.settings.division)) }
        } label: {
            Label("Añadir", systemImage: "plus")
        }
    }

    private func load(_ item: PhotosPickerItem) async {
        guard let data = try? await item.loadTransferable(type: Data.self), let image = UIImage(data: data) else {
            errorMessage = "No se ha podido abrir la foto."
            return
        }
        await read(image)
    }

    private func read(_ image: UIImage) async {
        isReading = true
        defer { isReading = false }
        do {
            let result = try await PhotoReader.read(image)
            draft = Draft(workout: result.workout.withOfficialWeights(store.settings.division), image: image, note: result.note)
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

private struct WorkoutRow: View {
    let workout: Workout

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(workout.name).font(Theme.semibold(24))
            Text(workout.blocks.map(describe).joined(separator: "\n"))
                .font(.subheadline).foregroundStyle(Theme.muted).lineLimit(3)
        }
        .card(showsBar: true)
        .contentShape(Rectangle())
    }

    private func describe(_ block: Block) -> String {
        let names = block.stations.map(\.title).joined(separator: ", ")
        return block.formatText.isEmpty ? names : "\(block.formatText): \(names)"
    }
}

struct PasteTextView: View {
    let onParsed: (Workout) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var text = ""

    private var parsed: Workout { TextParser.parse(text) }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("3 rondas\n1000 m run\n50 wall balls 9 kg\ndescanso 2'", text: $text, axis: .vertical)
                        .lineLimit(8...20)
                } footer: {
                    Text(text.isEmpty ? "Un ejercicio por línea." : "Detectado: \(parsed.summary)")
                }
            }
            .navigationTitle("Pegar texto")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancelar") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Seguir") {
                        let workout = parsed
                        dismiss()
                        // La hoja del editor se abre cuando esta ya se ha cerrado.
                        Task {
                            try? await Task.sleep(for: .milliseconds(500))
                            onParsed(workout)
                        }
                    }
                    .prominent()
                    .disabled(parsed.blocks.isEmpty)
                }
            }
        }
    }
}

struct CameraView: UIViewControllerRepresentable {
    let onImage: (UIImage) -> Void
    @Environment(\.dismiss) private var dismiss

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = .camera
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ controller: UIImagePickerController, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let parent: CameraView
        init(_ parent: CameraView) { self.parent = parent }

        func imagePickerController(_ picker: UIImagePickerController,
                                   didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            parent.dismiss()
            if let image = info[.originalImage] as? UIImage { parent.onImage(image) }
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) { parent.dismiss() }
    }
}
