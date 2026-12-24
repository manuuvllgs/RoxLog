import SwiftUI

/// Fotos del centro Full Hybrid, incluidas en la app. El valor es su nombre en Assets.
enum BackdropPlace: String {
    case loading = "FondoCarga"
    case workouts = "FondoEntrenos"
    case history = "FondoHistorial"
    case settings = "FondoAjustes"
}

/// Fondo de una pantalla. En las pestañas, la foto ocupa la parte de arriba y se funde con el color de la app;
/// en la de carga, toda la pantalla.
struct Backdrop: View {
    let place: BackdropPlace

    var body: some View {
        ZStack(alignment: .top) {
            Theme.background
            if place == .loading {
                Color.clear
                    .overlay { Image(place.rawValue).resizable().scaledToFill() }
                    .clipped()
                shade([(0, 0.35), (0.3, 0), (0.58, 0), (0.86, 0.95), (1, 0.95)])
            } else {
                Image(place.rawValue).resizable().scaledToFit()
                    .mask { LinearGradient(stops: [.init(color: .black, location: 0.35), .init(color: .black.opacity(0.55), location: 0.65),
                                                    .init(color: .black.opacity(0.15), location: 0.87), .init(color: .clear, location: 1)],
                                           startPoint: .top, endPoint: .bottom) }
                // Más oscuro arriba, donde van la hora y el título.
                shade([(0, 0.62), (0.22, 0.15), (0.45, 0.25), (0.62, 0)])
            }
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }

    private func shade(_ stops: [(CGFloat, Double)]) -> LinearGradient {
        LinearGradient(stops: stops.map { .init(color: Theme.background.opacity($0.1), location: $0.0) },
                       startPoint: .top, endPoint: .bottom)
    }
}

/// Zigzag como las lámparas del centro.
struct ZigzagLine: Shape {
    nonisolated func path(in rect: CGRect) -> Path {
        var path = Path()
        let steps = 8
        for i in 0...steps {
            let point = CGPoint(x: rect.minX + rect.width * CGFloat(i) / CGFloat(steps), y: i % 2 == 0 ? rect.minY : rect.maxY)
            if i == 0 { path.move(to: point) } else { path.addLine(to: point) }
        }
        return path
    }
}

/// Fondo de las filas: deja intuir la foto sin perder contraste.
struct CardBackground: View {
    var showsAccent = false

    var body: some View {
        LinearGradient(colors: [Color(hex: 0x262A2E).opacity(0.96), Color(hex: 0x181B1E).opacity(0.9)],
                       startPoint: .leading, endPoint: .trailing)
            .overlay(alignment: .leading) {
                if showsAccent {
                    LinearGradient(colors: [Theme.accent, Theme.accent.opacity(0.25)], startPoint: .top, endPoint: .bottom)
                        .frame(width: 3)
                }
            }
    }
}

extension View {
    func backdrop(_ place: BackdropPlace) -> some View {
        scrollContentBackground(.hidden).background { Backdrop(place: place) }
    }

    /// Panel para mensajes que van directamente sobre la foto.
    func panel() -> some View {
        frame(maxWidth: 320, maxHeight: 230).background(.regularMaterial, in: RoundedRectangle(cornerRadius: 26))
    }
}

/// Se ve un momento al abrir la app. Al tocarla se quita.
struct LoadingScreen: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isVisible = true
    @State private var isDrawn = false

    var body: some View {
        if isVisible {
            ZStack(alignment: .bottom) {
                Backdrop(place: .loading)
                    .scaleEffect(isDrawn || reduceMotion ? 1 : 1.06)
                VStack(spacing: 0) {
                    ZigzagLine()
                        .trim(from: 0, to: isDrawn || reduceMotion ? 1 : 0)
                        .stroke(Theme.accent, style: StrokeStyle(lineWidth: 3, lineJoin: .miter))
                        .frame(height: 20)
                        .shadow(color: Theme.accent.opacity(0.8), radius: 8)
                        .padding(.bottom, 14)
                    Text("RoxLog").font(Theme.bold(76)).foregroundStyle(Theme.accent)
                    Text("De la pizarra a tu muñeca").font(Theme.semibold(21)).foregroundStyle(Theme.text)
                }
                .padding(.bottom, 44)
            }
            .contentShape(Rectangle())
            .onTapGesture { hide() }
            .transition(.opacity)
            .onAppear { withAnimation(.easeOut(duration: 1.1)) { isDrawn = true } }
            .task {
                try? await Task.sleep(for: .seconds(1.7))
                hide()
            }
        }
    }

    private func hide() { withAnimation(.easeOut(duration: 0.35)) { isVisible = false } }
}
