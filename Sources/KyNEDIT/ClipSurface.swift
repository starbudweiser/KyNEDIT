import SwiftUI
import AppKit

/// Zone d'image du lecteur, partagée entre le panneau de l'explorateur et le plein écran : applique le zoom choisi
/// (ajuster, ou un pourcentage de la taille native avec défilement pour se déplacer dedans), la rotation/le miroir,
/// et le repère de cadre « écran large » (façon Kyno).
struct ClipSurface: View {
    let model: AppModel
    private var p: PlayerModel { model.player }
    /// Points par pixel physique de l'écran (2 sur Retina) : à 100 %, un pixel du clip doit occuper un pixel
    /// d'écran, donc autant de *points* que l'inverse de cette échelle, sinon l'image apparaît deux fois trop grande.
    @Environment(\.displayScale) private var displayScale

    /// Taille native de l'image, orientée selon la rotation choisie (90°/270° échangent largeur et hauteur) :
    /// ainsi le reste de la mise en page (ajustement, défilement en pourcentage) voit directement le bon rapport.
    private var nativeSize: CGSize? {
        guard let i = model.selectedInfo, i.width > 0, i.height > 0 else { return nil }
        let swapped = p.rotation == 90 || p.rotation == 270
        return swapped ? CGSize(width: CGFloat(i.height), height: CGFloat(i.width)) : CGSize(width: CGFloat(i.width), height: CGFloat(i.height))
    }

    var body: some View {
        GeometryReader { geo in
            Group {
                if case .percent(let pct) = p.zoom, let native = nativeSize {
                    let factor = CGFloat(pct) / 100 / displayScale
                    let size = CGSize(width: native.width * factor, height: native.height * factor)
                    ScrollView([.horizontal, .vertical]) {
                        transformed(fitSize: size)
                            .frame(minWidth: geo.size.width, minHeight: geo.size.height)
                    }
                } else {
                    transformed(fitSize: fittedSize(in: geo.size))
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .onAppear { updateFitPercent(geo.size) }
                        .onChange(of: geo.size) { _, s in updateFitPercent(s) }
                        .onChange(of: nativeSize) { _, _ in updateFitPercent(geo.size) }
                }
            }
        }
    }

    private func fittedSize(in container: CGSize) -> CGSize {
        guard let native = nativeSize, native.width > 0, native.height > 0 else { return container }
        let scale = min(container.width / native.width, container.height / native.height)
        return CGSize(width: native.width * scale, height: native.height * scale)
    }

    /// Pourcentage « Ajuster » affiché façon Kyno (« Fit 40 % ») : la même échelle que `fittedSize`, mais exprimée
    /// dans l'unité du zoom en pourcentage (100 % = un pixel du clip pour un pixel d'écran, voir `displayScale`).
    private func updateFitPercent(_ container: CGSize) {
        guard let native = nativeSize, native.width > 0, native.height > 0, container.width > 0, container.height > 0 else {
            p.fitPercent = nil; return
        }
        let scale = min(container.width / native.width, container.height / native.height)
        p.fitPercent = Int((scale * displayScale * 100).rounded())
    }

    /// Place `content` dans son orientation naturelle (pré-rotation), la tourne, puis reverrouille le cadre final
    /// à `fitSize` — qui, lui, tient déjà compte de la rotation — pour que la mise en page autour ne se décale pas.
    @ViewBuilder private func transformed(fitSize: CGSize) -> some View {
        let swapped = p.rotation == 90 || p.rotation == 270
        let preRotateSize = swapped ? CGSize(width: fitSize.height, height: fitSize.width) : fitSize
        ZStack {
            content
                // Pas de .aspectRatio(contentMode: .fit) ici : `preRotateSize` est déjà calculé (via `nativeSize`,
                // `fittedSize`/le pourcentage de zoom) exactement au bon rapport du clip. En rajouter un sur
                // `content` — qui n'a pas de taille intrinsèque propre (VideoSurface est une NSViewRepresentable nue) —
                // le fait retomber sur un rapport 1:1 par défaut : la vidéo se retrouvait comprimée dans un carré,
                // cerné de bandes noires, au lieu de remplir le cadre déjà correctement proportionné.
                .frame(width: preRotateSize.width, height: preRotateSize.height)
                .rotationEffect(.degrees(Double(p.rotation)))
                .scaleEffect(x: p.flipH ? -1 : 1, y: p.flipV ? -1 : 1)
            if p.widescreenEnabled {
                WidescreenGuide().frame(width: fitSize.width, height: fitSize.height)
            }
        }
        .frame(width: fitSize.width, height: fitSize.height)
    }

    @ViewBuilder private var content: some View {
        if p.usesBRAW {
            if let img = p.brawImage { Image(decorative: img, scale: 1).resizable() } else { Color.black }
        } else if p.playable {
            VideoSurface(player: p.player)
        } else {
            Text(L(p.clip?.isRaw == true ? "player.raw" : "player.unsupported")).font(.system(size: 12)).foregroundColor(Socle.subtle)
                .multilineTextAlignment(.center).padding(16)
        }
    }
}

/// Repère de cadrage « écran large » (façon Kyno) : masque les bandes au-delà d'un rapport 2.35:1, pour composer
/// sans que ce masquage touche à l'image elle-même (juste un guide visuel, retiré au clic sur le bouton).
private struct WidescreenGuide: View {
    private static let targetRatio: CGFloat = 2.35
    var body: some View {
        GeometryReader { geo in
            let guideHeight = min(geo.size.height, geo.size.width / Self.targetRatio)
            let bar = max(0, (geo.size.height - guideHeight) / 2)
            VStack(spacing: 0) {
                Color.black.opacity(0.75).frame(height: bar)
                Spacer(minLength: 0)
                Color.black.opacity(0.75).frame(height: bar)
            }
        }
        .allowsHitTesting(false)
    }
}

/// Barre « Ajuster / pourcentages » façon Kyno.
struct ZoomControl: View {
    let model: AppModel
    private var p: PlayerModel { model.player }
    private static let presets = [25, 50, 75, 100, 200, 400, 800]

    var body: some View {
        Menu {
            Button(L("zoom.fit")) { p.zoom = .fit }
            Divider()
            ForEach(Self.presets, id: \.self) { pct in Button("\(pct)%") { p.zoom = .percent(pct) } }
        } label: {
            HStack(spacing: 4) {
                Text(zoomLabel).font(.system(size: 12, weight: .semibold)).tracking(0.5).monospacedDigit()
                Text("⌄").font(.system(size: 8)).foregroundColor(Socle.subtle)
            }
            .padding(.horizontal, 14).frame(height: 28).frame(minWidth: 60)
            .background(Socle.control, in: RoundedRectangle(cornerRadius: 5))
            .foregroundColor(Socle.text)
        }.menuStyle(.button).buttonStyle(.plain).menuIndicator(.hidden).fixedSize()
    }

    /// « Fit » seul tant que la taille réelle n'est pas encore connue, puis « Fit 40% » comme chez Kyno.
    private var zoomLabel: String {
        if case .percent(let pct) = p.zoom { return "\(pct)%" }
        guard let fp = p.fitPercent else { return L("zoom.fit") }
        return "\(L("zoom.fit")) \(fp)%"
    }
}

/// Menu « Affichage » façon Kyno : rotation et miroir de l'image, LUT caméra/créatif, et filtres de confort
/// (zebra, repère écran large) — remplace l'ancien bouton « LUT » isolé, qui n'avait pas assez de place pour
/// son intitulé une fois `.fixedSize()` retiré (d'où le symptôme « les LUT ont disparu »).
struct ViewMenu: View {
    let model: AppModel
    private var p: PlayerModel { model.player }
    private static let rotations = [0, 90, 180, 270]

    var body: some View {
        Menu {
            Section(L("view.rotate")) {
                ForEach(Self.rotations, id: \.self) { deg in
                    Button { p.rotation = deg } label: { checkable("\(deg)°", p.rotation == deg) }
                }
            }
            Section(L("view.flip")) {
                Button { p.flipH.toggle() } label: { checkable(L("view.flip.h"), p.flipH) }
                Button { p.flipV.toggle() } label: { checkable(L("view.flip.v"), p.flipV) }
            }
            Section(L("view.cameralut")) {
                LUTMenuContent(nodes: LUTLibrary.tree) { p.applyLUT($0) }
                if p.lutName != nil { Button(L("player.nolut")) { p.applyLUT(nil) } }
                Button(L("player.lut.choose")) { chooseLUT() }
            }
            Section(L("view.creativelut")) {
                Menu(L("view.creativeluts")) {}.disabled(true)
            }
            Section(L("view.filters")) {
                Button { p.zebraEnabled.toggle() } label: { checkable(L("view.zebra"), p.zebraEnabled) }
                    .keyboardShortcut("e", modifiers: [.control, .option])
                Button { p.widescreenEnabled.toggle() } label: { checkable(L("view.widescreen"), p.widescreenEnabled) }
                    .keyboardShortcut("w", modifiers: [.control, .option])
            }
        } label: {
            HStack(spacing: 4) {
                Text(L("view.menu")).font(.system(size: 12, weight: .semibold)).tracking(0.5).lineLimit(1)
                Text("⌄").font(.system(size: 8)).foregroundColor(Socle.subtle)
            }
            .padding(.horizontal, 14).frame(height: 28).frame(minWidth: 60)
            .background(Socle.control, in: RoundedRectangle(cornerRadius: 5))
            .foregroundColor(Socle.text)
        }.menuStyle(.button).buttonStyle(.plain).menuIndicator(.hidden).fixedSize()
    }

    @ViewBuilder private func checkable(_ title: String, _ on: Bool) -> some View {
        if on { Label(title, systemImage: "checkmark") } else { Text(title) }
    }

    private func chooseLUT() {
        let panel = NSOpenPanel(); panel.allowedContentTypes = [.init(filenameExtension: "cube")!]; panel.allowsMultipleSelection = false
        if panel.runModal() == .OK, let url = panel.url { p.applyLUT(url) }
    }
}
