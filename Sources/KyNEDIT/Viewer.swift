import SwiftUI
import AppKit

/// Image du lecteur, commune au panneau et à la visionneuse : ajustée, zoomée avec défilement, ou coupée.
struct PreviewSurface: View {
    let model: AppModel
    private var p: PlayerModel { model.player }
    @Environment(\.displayScale) private var scale

    var body: some View {
        ZStack {
            Color.black
            if p.previewOff { message(L("preview.off")) }
            else if !p.playable && !p.usesBRAW { message(L(p.clip?.isRaw == true ? "player.raw" : "player.unsupported")) }
            else if p.zoom > 0, let i = model.selectedInfo, i.width > 0 {
                let f = Double(p.zoom) / 100 / scale
                GeometryReader { g in
                    ScrollView([.horizontal, .vertical]) {
                        picture.frame(width: Double(i.width) * f, height: Double(i.height) * f)
                            .frame(minWidth: g.size.width, minHeight: g.size.height)
                    }
                }
            } else { picture }
        }.clipped()
    }

    @ViewBuilder private var picture: some View {
        if p.usesBRAW { if let img = p.brawImage { Image(decorative: img, scale: 1).resizable().aspectRatio(contentMode: .fit) } else { Color.black } }
        else { VideoSurface(player: p.player) }
    }
    private func message(_ t: String) -> some View { Text(t).font(.system(size: 12)).foregroundColor(Socle.subtle).multilineTextAlignment(.center).padding(16) }
}

/// Zoom, aperçu coupé ou non, plein écran.
struct PreviewControls: View {
    let model: AppModel
    var fullScreenButton = true
    private var p: PlayerModel { model.player }

    var body: some View {
        HStack(spacing: 4) {
            Menu {
                Button(L("zoom.fit")) { p.zoom = 0 }
                ForEach([25, 50, 100, 200, 400], id: \.self) { z in Button("\(z) %") { p.zoom = z } }
            } label: { chip { Text(p.zoom == 0 ? L("zoom.fit") : "\(p.zoom) %").font(.system(size: 11)) } }
                .menuStyle(.button).buttonStyle(.plain).menuIndicator(.hidden).fixedSize()
            chip { Image(systemName: p.previewOff ? "eye.slash" : "eye").font(.system(size: 11)) }
                .help(L(p.previewOff ? "preview.show" : "preview.hide")).onTapGesture { p.previewOff.toggle() }
            if fullScreenButton {
                chip { Image(systemName: "arrow.up.left.and.arrow.down.right").font(.system(size: 11)) }
                    .help(L("viewer.open")).onTapGesture { model.openViewer() }
            }
        }
    }
    private func chip<C: View>(@ViewBuilder _ c: () -> C) -> some View {
        c().foregroundColor(.white).padding(.horizontal, 7).frame(height: 22).background(.black.opacity(0.65), in: RoundedRectangle(cornerRadius: 4)).contentShape(Rectangle())
    }
}

/// Visionneuse plein écran, posée sur la fenêtre principale (pas de seconde fenêtre).
struct ViewerView: View {
    let model: AppModel
    private var p: PlayerModel { model.player }
    @State private var shown = true
    @State private var hide: Task<Void, Never>?

    var body: some View {
        ZStack {
            Color.black
            PreviewSurface(model: model)
            VStack(spacing: 0) {
                HStack(spacing: 10) {
                    Color.clear.frame(width: 80, height: 1)
                    Text(p.clip?.name ?? "").font(.system(size: 13, weight: .semibold)).foregroundColor(.white).lineLimit(1).truncationMode(.middle)
                    Spacer()
                    PreviewControls(model: model, fullScreenButton: false)
                    Image(systemName: "xmark").foregroundColor(.white).frame(width: 28, height: 22).contentShape(Rectangle())
                        .help(L("viewer.close")).onTapGesture { model.closeViewer() }
                }.padding(.leading, 12).padding(.trailing, 18).frame(height: 52).background(.black.opacity(0.6))
                Spacer()
                VStack(spacing: 8) {
                    Timeline(model: p)
                    HStack(spacing: 14) {
                        Text(p.timecode).font(.system(size: 14, weight: .semibold).monospacedDigit()).foregroundColor(.white).fixedSize()
                        Text("\(L("player.in")) \(p.markIn.map { PlayerModel.timecode($0, fps: p.fps) } ?? "—")   \(L("player.out")) \(p.markOut.map { PlayerModel.timecode($0, fps: p.fps) } ?? "—")")
                            .font(.system(size: 11).monospacedDigit()).foregroundColor(.white.opacity(0.75)).lineLimit(1)
                        Spacer()
                        Text(L("viewer.hint")).font(.system(size: 11)).foregroundColor(.white.opacity(0.55)).lineLimit(1)
                    }
                }.padding(16).background(.black.opacity(0.6))
            }.opacity(shown ? 1 : 0)
        }
        .onContinuousHover { if case .active = $0 { wake() } }
        .onAppear { wake() }
        .onChange(of: p.clip?.path) { wake() }
    }

    /// Les commandes s'effacent après quelques secondes sans mouvement.
    private func wake() {
        shown = true; hide?.cancel()
        hide = Task { try? await Task.sleep(for: .seconds(3)); if !Task.isCancelled { withAnimation(.easeOut(duration: 0.25)) { shown = false } } }
    }
}
