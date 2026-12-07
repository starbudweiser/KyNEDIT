import SwiftUI
import AppKit

/// Fenêtre plein écran ouverte par un double-clic sur un clip : une seule instance, réutilisée.
/// Les touches (I/O, JKL, flèches, échap) passent par le moniteur global de AppModel, pas par cette vue.
@MainActor
enum FullScreenPlayer {
    private static var window: NSWindow?
    private static var delegate: WindowCloseDelegate?

    static func present(model: AppModel) {
        if window == nil {
            let w = NSWindow(contentRect: NSScreen.main?.frame ?? NSRect(x: 0, y: 0, width: 1280, height: 720),
                              styleMask: [.titled, .closable, .resizable, .fullSizeContentView],
                              backing: .buffered, defer: false)
            w.isReleasedWhenClosed = false
            w.titleVisibility = .hidden; w.titlebarAppearsTransparent = true
            w.backgroundColor = .black
            w.contentView = NSHostingView(rootView: FullScreenPlayerView(model: model))
            let d = WindowCloseDelegate(
                onClose: { model.fullScreen = false; model.layoutToken += 1 },
                onExitedFullScreen: { w.close(); model.layoutToken += 1; nudgeMainWindow(excluding: w) })
            w.delegate = d; delegate = d
            window = w
        }
        window?.makeKeyAndOrderFront(nil)
        if window?.styleMask.contains(.fullScreen) == false { window?.toggleFullScreen(nil) }
    }

    /// Ferme la fenêtre : si elle est en plein écran natif, on attend la fin réelle de l'animation de sortie
    /// (windowDidExitFullScreen) avant de close() — un délai fixe arrive parfois avant la fin de l'animation système,
    /// ce qui laisse la fenêtre ouverte, redevenue flottante, au lieu de se fermer.
    static func dismiss(model: AppModel) {
        guard let w = window else { return }
        if w.styleMask.contains(.fullScreen) {
            w.toggleFullScreen(nil)
        } else {
            w.close()
        }
    }

    /// Après la transition plein écran (Space switch), la fenêtre principale reste parfois mise en page
    /// avec son contenu décalé de quelques points sur la gauche (colonne de dossiers tronquée) tant qu'elle
    /// n'est pas redimensionnée — AppKit ne relance pas son layout tout seul après le changement de Space.
    /// On force ce recalcul en variant sa largeur d'un point, aller-retour, juste après la fermeture.
    private static func nudgeMainWindow(excluding fsWindow: NSWindow) {
        guard let main = NSApp.windows.first(where: { $0 !== fsWindow && $0.isVisible && $0.contentView != nil }) else { return }
        var f = main.frame
        f.size.width += 2
        main.setFrame(f, display: true)
        f.size.width -= 2
        main.setFrame(f, display: true)
    }
}

private final class WindowCloseDelegate: NSObject, NSWindowDelegate {
    let onClose: @MainActor () -> Void
    let onExitedFullScreen: @MainActor () -> Void
    init(onClose: @escaping @MainActor () -> Void, onExitedFullScreen: @escaping @MainActor () -> Void) {
        self.onClose = onClose; self.onExitedFullScreen = onExitedFullScreen
    }
    func windowWillClose(_ notification: Notification) { MainActor.assumeIsolated { onClose() } }
    func windowDidExitFullScreen(_ notification: Notification) { MainActor.assumeIsolated { onExitedFullScreen() } }
}

struct FullScreenPlayerView: View {
    let model: AppModel
    private var p: PlayerModel { model.player }
    /// Commandes visibles : montrées au moindre mouvement de souris ou raccourci (voir `activityTick`), cachées après
    /// quelques secondes d'inactivité ou tout de suite si on clique sur l'image — comme le lecteur de QuickTime.
    @State private var controlsVisible = true
    @State private var hideTask: Task<Void, Never>?

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            ClipSurface(model: model)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .contentShape(Rectangle())
                .onTapGesture { controlsVisible ? hide() : wake() }
            VStack {
                Spacer()
                VStack(spacing: 10) {
                    Timeline(model: p)
                    HStack(spacing: 14) {
                        Text(p.clip?.name ?? "").font(.system(size: 13, weight: .semibold)).foregroundColor(.white).lineLimit(1)
                        Spacer()
                        Text("\(L("player.in")) \(p.markIn.map { PlayerModel.timecode($0, fps: p.fps) } ?? "—")   \(L("player.out")) \(p.markOut.map { PlayerModel.timecode($0, fps: p.fps) } ?? "—")")
                            .font(.system(size: 11).monospacedDigit()).foregroundColor(.white.opacity(0.7))
                        Text(p.timecode).font(.system(size: 14, weight: .semibold).monospacedDigit()).foregroundColor(.white)
                    }
                }.padding(.horizontal, 18).padding(.vertical, 12).background(.black.opacity(0.5))
            }
            .opacity(controlsVisible ? 1 : 0)
            VStack {
                HStack { Spacer()
                    ViewMenu(model: model)
                    ZoomControl(model: model)
                    Text("✕").font(.system(size: 16)).foregroundColor(.white.opacity(0.8))
                        .padding(10).contentShape(Rectangle()).onTapGesture { model.closeFullScreen() }
                }.padding(.trailing, 8)
                Spacer()
            }
            .opacity(controlsVisible ? 1 : 0)
        }
        .animation(.easeInOut(duration: 0.2), value: controlsVisible)
        .onContinuousHover { phase in if case .active = phase { wake() } }
        .onAppear { wake() }
        .onChange(of: p.activityTick) { _, _ in wake() }
    }

    private func wake() {
        controlsVisible = true
        hideTask?.cancel()
        hideTask = Task {
            try? await Task.sleep(for: .seconds(2.5))
            if !Task.isCancelled { controlsVisible = false }
        }
    }
    private func hide() {
        hideTask?.cancel(); hideTask = nil
        controlsVisible = false
    }
}
