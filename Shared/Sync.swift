import Foundation
import WatchConnectivity

/// Comunicación iPhone <-> reloj.
/// - Entrenos: iPhone -> reloj, siempre la lista completa más reciente.
/// - Sesiones: reloj -> iPhone, un archivo por sesión que se conserva hasta que llega.
final class Sync: NSObject, WCSessionDelegate, @unchecked Sendable {
    static let shared = Sync()

    /// Se llaman en el hilo principal.
    var onWorkouts: (@MainActor ([Workout]) -> Void)?
    var onSession: (@MainActor (SessionResult) -> Void)?
    var onActivated: (@MainActor () -> Void)?
    var onPendingChanged: (@MainActor (Int) -> Void)?

    private static let workoutsKey = "workouts"

    func activate() {
        guard WCSession.isSupported() else { return }
        WCSession.default.delegate = self
        WCSession.default.activate()
    }

    // MARK: iPhone -> reloj

    func send(workouts: [Workout]) {
        guard WCSession.isSupported(), WCSession.default.activationState == .activated,
              let data = try? JSONEncoder().encode(workouts) else { return }
        try? WCSession.default.updateApplicationContext([Self.workoutsKey: data])
    }

    private func receive(context: [String: Any]) {
        guard let data = context[Self.workoutsKey] as? Data,
              let workouts = try? JSONDecoder().decode([Workout].self, from: data) else { return }
        Task { @MainActor in self.onWorkouts?(workouts) }
    }

    // MARK: Reloj -> iPhone

    private var pendingFolder: URL {
        let url = URL.documentsDirectory.appending(path: "Pendientes")
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    private var pendingFiles: [URL] {
        let files = try? FileManager.default.contentsOfDirectory(at: pendingFolder, includingPropertiesForKeys: nil)
        return (files ?? []).filter { $0.pathExtension == "json" }
    }

    func send(session: SessionResult) {
        guard let data = try? JSONEncoder().encode(session) else { return }
        try? data.write(to: pendingFolder.appending(path: "\(session.id.uuidString).json"), options: .atomic)
        flushPending()
    }

    func flushPending() {
        let files = pendingFiles
        reportPending()
        guard WCSession.isSupported(), WCSession.default.activationState == .activated else { return }
        #if targetEnvironment(simulator)
        // El simulador no entrega archivos en segundo plano, pero sí mensajes directos.
        guard WCSession.default.isReachable else { return }
        for file in files {
            guard let data = try? Data(contentsOf: file) else { continue }
            WCSession.default.sendMessageData(data, replyHandler: { _ in
                try? FileManager.default.removeItem(at: file)
                self.reportPending()
            }, errorHandler: nil)
        }
        #else
        let inFlight = Set(WCSession.default.outstandingFileTransfers.map { $0.file.fileURL.lastPathComponent })
        for file in files where !inFlight.contains(file.lastPathComponent) {
            WCSession.default.transferFile(file, metadata: nil)
        }
        #endif
    }

    private func reportPending() {
        let count = pendingFiles.count
        Task { @MainActor in self.onPendingChanged?(count) }
    }

    private func receive(sessionData: Data) {
        guard let result = try? JSONDecoder().decode(SessionResult.self, from: sessionData) else { return }
        Task { @MainActor in self.onSession?(result) }
    }

    // MARK: WCSessionDelegate

    func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: Error?) {
        guard activationState == .activated else { return }
        receive(context: session.receivedApplicationContext)
        flushPending()
        Task { @MainActor in self.onActivated?() }
    }

    func session(_ session: WCSession, didReceiveApplicationContext applicationContext: [String: Any]) {
        receive(context: applicationContext)
    }

    func session(_ session: WCSession, didReceive file: WCSessionFile) {
        // Hay que leerlo aquí: el sistema borra el archivo al salir de este método.
        if let data = try? Data(contentsOf: file.fileURL) { receive(sessionData: data) }
    }

    func session(_ session: WCSession, didReceiveMessageData messageData: Data, replyHandler: @escaping (Data) -> Void) {
        receive(sessionData: messageData)
        replyHandler(Data())
    }

    func session(_ session: WCSession, didFinish fileTransfer: WCSessionFileTransfer, error: Error?) {
        if error == nil { try? FileManager.default.removeItem(at: fileTransfer.file.fileURL) }
        reportPending()
    }

    func sessionReachabilityDidChange(_ session: WCSession) {
        flushPending()
    }

    #if os(iOS)
    func sessionDidBecomeInactive(_ session: WCSession) {}
    func sessionDidDeactivate(_ session: WCSession) { session.activate() }
    func sessionWatchStateDidChange(_ session: WCSession) {
        Task { @MainActor in self.onActivated?() }
    }
    #endif
}
