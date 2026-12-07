import SwiftUI
import AppKit

enum Tab: CaseIterable { case explorer, atelier, convert, offload, exports, performance
    var key: String { switch self { case .explorer: "tab.explorer"; case .atelier: "tab.atelier"; case .convert: "tab.convert"; case .offload: "tab.offload"; case .exports: "tab.exports"; case .performance: "tab.performance" } }
}

struct ContentView: View {
    @Bindable var model: AppModel
    @State private var sidebarWidth: CGFloat = 220
    @State private var sidebarDragStart: CGFloat?
    private var tab: Tab { get { model.tab } nonmutating set { model.tab = newValue } }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                Color.clear.frame(width: 80, height: 1) // boutons de fenêtre (règle Socle : départ du nom à 104 px)
                Brand.text(Brand.name).font(.system(size: 13, weight: .semibold)).foregroundColor(Socle.textStrong)
                ForEach(Tab.allCases, id: \.self) { t in
                    Text(L(t.key) + (t == .exports && model.exports.pendingCount > 0 ? " (\(model.exports.pendingCount))" : "")).font(.system(size: 12))
                        .padding(.horizontal, 12).frame(height: 28)
                        .background(tab == t ? Socle.control : .clear, in: RoundedRectangle(cornerRadius: 5))
                        .foregroundColor(tab == t ? Socle.textStrong : Socle.muted)
                        .onTapGesture { tab = t }
                }
                Spacer()
                TextField(L("search.placeholder"), text: $model.query).textFieldStyle(.plain)
                    .padding(.horizontal, 10).frame(height: 28).frame(maxWidth: 360)
                    .background(Socle.sunken, in: RoundedRectangle(cornerRadius: 5))
                if model.root != nil { button(L("action.open")) { model.chooseFolder() } }
            }
            .padding(.leading, 12).padding(.trailing, 18).frame(height: 52).background(Socle.surface)
            .contentShape(Rectangle())
            .onTapGesture(count: 2) { TrafficLights.zoomOrMinimize() }
            Divider().overlay(Socle.border)
            if tab == .performance { PerformanceView() }
            else if tab == .atelier { AtelierView(app: model) }
            else if tab == .convert { ConvertView(app: model) }
            else if tab == .offload { OffloadView(m: model.offload) }
            else if tab == .exports { ExportsView(queue: model.exports) }
            else { GeometryReader { geo in
                // Panneaux latéraux (dossiers, inspecteur) à largeur fixe ; seule la grille/liste du milieu
                // s'adapte à l'espace réellement restant. Le bug d'origine : l'HStack ci-dessous, livré à
                // lui-même, peut réclamer plus large que la fenêtre (le contenu de la grille ne se limite pas
                // toujours spontanément à l'espace proposé) et déborder du bord droit — rognant l'inspecteur
                // sans ellipse, comme si son texte était simplement coupé par le bord de la fenêtre (ce qu'il
                // est). On impose donc explicitement la largeur de la grille (reste = fenêtre − panneaux fixes,
                // jamais négatif) et on force toute la rangée à ne jamais dépasser geo.size, en points : aucun
                // nombre de pixels fixe, donc valable quel que soit l'écran ou le facteur d'échelle Retina.
                // Bug d'AppKit distinct, non résolu en profondeur malgré de nombreux essais : quand l'espace à
                // droite du panneau de dossiers (grille + inspecteur, "reste") descend sous ~1150-1200 pt, le bord
                // droit du contenu peut être rogné par la fenêtre elle-même (pas par notre mise en page SwiftUI,
                // qui reste correcte — vérifié : même en bornant explicitement chaque largeur et en forçant un vrai
                // passage de mise en page AppKit, le rognage persiste). En l'absence d'un correctif propre à la
                // cause, on empêche d'atteindre cette zone en limitant la largeur du panneau de dossiers à ce que
                // la fenêtre ACTUELLE peut lui laisser sans y tomber — une marge en points (indépendante de l'écran
                // et du facteur Retina), pas un nombre de pixels fixe pour une taille de fenêtre donnée.
                let safeRightSide: CGFloat = 1200
                let sidebarMax = max(140, min(480, geo.size.width - safeRightSide))
                let effectiveSidebarWidth = min(sidebarWidth, sidebarMax)
                let inspectorWidth: CGFloat = model.selected != nil ? 6 + 270 : 0
                let clipListWidth = max(0, geo.size.width - effectiveSidebarWidth - 6 - inspectorWidth)
                HStack(spacing: 0) {
                    // .id : force AppKit à reconstruire entièrement la ScrollView (pas seulement la repositionner) quand
                    // l'inspecteur/lecteur apparaît ou disparaît — seul moyen fiable trouvé contre le bug de rognage
                    // (voir commentaire sur Sidebar) ; sans effet de bord car l'état (dossier déployé, etc.) vit dans
                    // les FolderTreeNode du modèle, pas dans la vue.
                    Sidebar(model: model).frame(width: effectiveSidebarWidth).clipped().id(model.selected == nil)
                    // Poignée de redimensionnement : fait varier la largeur du panneau de dossiers par rapport au reste.
                    Divider().overlay(Socle.border)
                        .frame(width: 6).contentShape(Rectangle())
                        .onHover { inside in if inside { NSCursor.resizeLeftRight.push() } else { NSCursor.pop() } }
                        .gesture(DragGesture(minimumDistance: 1)
                            .onChanged { g in
                                if sidebarDragStart == nil { sidebarDragStart = sidebarWidth }
                                sidebarWidth = min(max(140, (sidebarDragStart ?? sidebarWidth) + g.translation.width), sidebarMax)
                            }
                            .onEnded { _ in sidebarDragStart = nil; model.layoutToken += 1 })
                    VStack(spacing: 0) {
                        HStack(spacing: 0) {
                            Group {
                                if model.root == nil { EmptyState(model: model) } else { ClipList(model: model) }
                            }.id(model.selected == nil)
                            .frame(width: clipListWidth).clipped()
                            // Largeur réelle de la grille (pour que haut/bas en vue grille sautent d'une vraie
                            // rangée, voir ClipGridLayout.columns) : déjà calculée ci-dessus, juste transmise au modèle.
                            .onAppear { model.gridWidth = clipListWidth }
                            .onChange(of: clipListWidth) { _, w in model.gridWidth = w }
                            if let sel = model.selected {
                                Divider().overlay(Socle.border)
                                InspectorPanel(model: model, clip: sel)
                            }
                        }
                        if model.selected != nil {
                            Divider().overlay(Socle.border)
                            PlayerPanel(model: model)
                        }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity).background(Socle.bg)
                }
                // Filet de sécurité : même si un calcul ci-dessus s'avérait de quelques points trop large, toute la
                // rangée reste bornée à la taille réellement disponible plutôt que de déborder de la fenêtre.
                .frame(width: geo.size.width, height: geo.size.height, alignment: .leading)
                .clipped()
                // Après un cycle plein écran (ou un redimensionnement de la poignée), on a vu le panneau de dossiers
                // et l'inspecteur se rogner sur un bord lors d'un redimensionnement SUIVANT, même après le léger
                // remuement de la fenêtre ci-dessus : seule la reconstruction complète de tout ce sous-arbre (pas
                // seulement de ses deux panneaux latéraux) s'est montrée fiable pour repartir d'une mise en page saine.
                .id(model.layoutToken)
            } }
        }
        .background(Socle.bg)
        .ignoresSafeArea(.container, edges: .top)
        .onAppear { model.installKeyMonitor() }
        .onAppear { if let a = ProcessInfo.processInfo.environment["KYNEDIT_ATELIER"] { model.atelier.add(urls: a.split(separator: ":").map { URL(fileURLWithPath: String($0)) }); model.tab = .atelier } }
        .sheet(isPresented: $model.showRename) { RenameSheet(model: model) }
        .onAppear { // au lancement : fenêtre à taille raisonnable, centrée dans l'écran
            DispatchQueue.main.async {
                guard let w = NSApp.windows.first(where: { $0.isVisible && $0.canBecomeMain }) else { return }
                TrafficLights.install(w)
                // On laisse AppKit choisir lui-même la taille de la fenêtre (zoom(nil) = le même calcul natif que
                // le bouton vert / Fenêtre > Zoom) plutôt qu'une formule maison ("min(1466, 95 % de l'écran)") :
                // ce calcul est piloté par le contenu réel, donc fiable quels que soient l'écran et son échelle —
                // vérifié sur deux configurations d'écran différentes, sans jamais reproduire le rognage ci-dessus.
                w.zoom(nil)
            }
        }
        .onAppear { // ouverture automatique d'un dossier pour les essais (KYNEDIT_OPEN=/chemin)
            if let p = ProcessInfo.processInfo.environment["KYNEDIT_OPEN"] { model.open(URL(fileURLWithPath: p)) }
        }
        // Filet complémentaire, pour d'autres accrocs ponctuels d'AppKit après un changement de forme du contenu
        // (indépendant du rognage ci-dessus, qui est maintenant évité en amont par sidebarMax) : on force un vrai
        // passage de mise en page + affichage sur la vue de contenu, idempotent donc sans risque à chaque
        // changement, avec un court délai qu'on relance à chaque nouveau changement — un seul passage après que
        // les changements (y compris un glisser continu) se sont arrêtés.
        .onChange(of: model.selected) { _, _ in scheduleNudge() }
        .onChange(of: sidebarWidth) { _, _ in scheduleNudge() }
    }

    @State private var nudgeWorkItem: DispatchWorkItem?

    private func scheduleNudge() {
        nudgeWorkItem?.cancel()
        let item = DispatchWorkItem {
            guard let w = NSApp.windows.first(where: { $0.isVisible && $0.canBecomeMain }), let v = w.contentView else { return }
            v.needsLayout = true
            v.layoutSubtreeIfNeeded()
            v.needsDisplay = true
            v.displayIfNeeded()
        }
        nudgeWorkItem = item
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15, execute: item)
    }
}

func button(_ title: String, main: Bool = false, action: @escaping () -> Void) -> some View {
    Button(action: action) {
        Text(title).font(.system(size: 12, weight: .semibold)).tracking(0.5).lineLimit(1).fixedSize()
            .padding(.horizontal, 14).frame(height: 28)
            .background(main ? Socle.action : Socle.control, in: RoundedRectangle(cornerRadius: 5))
            .foregroundColor(main ? Socle.onAction : Socle.text)
    }.buttonStyle(.plain)
}

struct EmptyState: View {
    let model: AppModel
    var body: some View {
        VStack(spacing: 14) {
            Text(L("empty.title")).font(.system(size: 15)).foregroundColor(Socle.textStrong)
            Brand.text(L("app.tagline")).foregroundColor(Socle.muted)
            button(L("action.open"), main: true) { model.chooseFolder() }
            Text(L("empty.note")).font(.system(size: 11)).foregroundColor(Socle.subtle)
        }
    }
}

struct Sidebar: View {
    let model: AppModel
    var body: some View {
        // Bug d'AppKit (pas le nôtre : reproduit même sans ScrollView à deux axes, par exemple en sélectionnant
        // un clip, ce qui fait apparaître l'inspecteur et le lecteur) : par moments le bord gauche de ce panneau
        // s'affiche rogné de quelques points, le temps d'un rafraîchissement — intermittent, pas lié de façon stable
        // à une marge précise (essayé jusqu'à 80 pt sans l'éliminer de façon fiable), donc vraisemblablement un
        // problème de composition d'image côté AppKit plutôt que notre mise en page. On n'en fait pas plus ici :
        // se rattraper tout seul semble être le comportement normal (prochain rafraîchissement).
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                SubfoldersToggle(model: model).padding(.bottom, 10)
                Text(L("sidebar.volumes").uppercased()).font(.system(size: 10.5)).tracking(0.8)
                    .foregroundColor(Socle.subtle).padding(.bottom, 4)
                ForEach(model.volumeNodes, id: \.url) { node in FolderRow(node: node, model: model) }
            }.padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(Socle.surface)
    }
}

/// Bouton « Sous-dossiers » du volet latéral : symbole seul par défaut (assez grand pour rester lisible),
/// avec son intitulé qui n'apparaît qu'au survol pour ne pas alourdir le haut du panneau.
private struct SubfoldersToggle: View {
    let model: AppModel
    @State private var hovering = false

    var body: some View {
        HStack(spacing: 7) {
            Image(systemName: model.includeSubfolders ? "folder.fill" : "folder")
                .font(.system(size: 16))
                .foregroundColor(model.includeSubfolders ? Socle.accentText : Socle.subtle)
                .frame(width: 18)
            if hovering {
                Text(L("filter.subfolders")).font(.system(size: 11.5)).foregroundColor(Socle.muted).lineLimit(1)
            }
        }
        .padding(.vertical, 3).padding(.horizontal, 2)
        .contentShape(Rectangle())
        .onTapGesture { model.includeSubfolders.toggle() }
        .onHover { hovering = $0 }
        .help(L("filter.subfolders"))
    }
}

struct ClipList: View {
    let model: AppModel
    var body: some View {
        VStack(spacing: 0) {
            HStack {
                // Nom du dossier + statut de scan : priorité de mise en page basse et tronqués sur une ligne,
                // pour que ce soit eux qui cèdent la place quand la fenêtre est étroite - jamais les filtres
                // (étoiles/labels) à droite, qui doivent toujours rester entièrement visibles.
                Text(model.root?.lastPathComponent ?? "").font(.system(size: 12, weight: .semibold)).foregroundColor(Socle.textStrong)
                    .lineLimit(1).truncationMode(.middle).layoutPriority(-1)
                Text(model.scanning ? L(model.scanned == 1 ? "scan.progress.one" : "scan.progress", model.scanned) : L(model.clips.count == 1 ? "scan.done.one" : "scan.done", model.clips.count))
                    .foregroundColor(Socle.muted).lineLimit(1).fixedSize().layoutPriority(-1)
                Spacer(minLength: 8)
                filters.layoutPriority(1)
                HStack(spacing: 2) {
                    ForEach([true, false], id: \.self) { g in
                        Text(L(g ? "view.grid" : "view.list")).font(.system(size: 12))
                            .padding(.horizontal, 9).padding(.vertical, 3)
                            .background(model.gridMode == g ? Color(hex: 0x404040) : Socle.control, in: RoundedRectangle(cornerRadius: 4))
                            .foregroundColor(model.gridMode == g ? Socle.textStrong : Socle.text)
                            .onTapGesture { model.gridMode = g }
                    }
                }.layoutPriority(1)
            }.padding(.horizontal, 16).padding(.vertical, 8)
            Divider().overlay(Color(hex: 0x2E2E2E))
            if model.gridMode {
                if model.clips.isEmpty && !model.scanning {
                    Text(L("empty.folder")).foregroundColor(Socle.subtle).frame(maxWidth: .infinity, maxHeight: .infinity)
                } else { ClipGrid(model: model) }
            } else {
            HStack(spacing: 0) {
                col(L("list.name"), nil); col(L("list.type"), 90); col(L("list.size"), 90); col(L("list.date"), 130)
            }.padding(.horizontal, 16).padding(.vertical, 5)
            Divider().overlay(Color(hex: 0x2E2E2E))
            if model.clips.isEmpty && !model.scanning {
                Text(L("empty.folder")).foregroundColor(Socle.subtle).frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                List(model.clips) { c in
                    HStack(spacing: 0) {
                        Text(c.name).lineLimit(1).foregroundColor(Socle.textStrong).frame(maxWidth: .infinity, alignment: .leading)
                        Text(L("kind.\(c.kind == .video ? "video" : c.kind == .audio ? "audio" : "image")") + " · " + c.ext.uppercased())
                            .foregroundColor(Socle.muted).frame(width: 90, alignment: .leading)
                        Text(ByteCountFormatter.string(fromByteCount: c.size, countStyle: .file))
                            .foregroundColor(Socle.muted).frame(width: 90, alignment: .leading)
                        Text(Date(timeIntervalSince1970: c.mtime).formatted(date: .abbreviated, time: .shortened))
                            .foregroundColor(Socle.muted).frame(width: 130, alignment: .leading)
                    }
                    .font(.system(size: 12)).listRowInsets(EdgeInsets(top: 3, leading: 4, bottom: 3, trailing: 7))
                    .listRowSeparator(.hidden).listRowBackground(model.selection.contains(c.path) ? Socle.control : Color.clear)
                    .contentShape(Rectangle())
                    .gesture(TapGesture(count: 2).onEnded { model.openFullScreen(c) }.exclusively(before: TapGesture(count: 1).onEnded { model.click(c) }))
                    .clipMenu(c, model)
                }
                .listStyle(.plain).scrollContentBackground(.hidden)
            }
            }
        }
    }
    private func filterLabel(_ t: String, active: Bool) -> some View {
        HStack(spacing: 4) { Text(t).lineLimit(1); Text("⌄").foregroundColor(Socle.subtle) }
            .font(.system(size: 11)).foregroundColor(active ? Socle.accentText : Socle.muted).padding(.horizontal, 8).frame(height: 24).background(Socle.control, in: RoundedRectangle(cornerRadius: 4))
    }
    private var filters: some View {
        HStack(spacing: 10) {
            Menu {
                Button(L("filter.res.all")) { model.heightMin = 0 }
                ForEach([(720, "HD 720+"), (1080, "Full HD 1080+"), (1440, "2K 1440+"), (2160, "UHD 2160+"), (4320, "8K 4320+")], id: \.0) { h in Button(h.1) { model.heightMin = h.0 } }
            } label: { filterLabel(model.heightMin == 0 ? L("filter.res") : "≥ \(model.heightMin)p", active: model.heightMin > 0) }
                .menuStyle(.button).buttonStyle(.plain).menuIndicator(.hidden).fixedSize()
            Menu {
                Button(L("filter.fps.all")) { model.fpsFilter = 0 }
                ForEach([23.976, 24, 25, 29.97, 30, 50, 59.94, 60], id: \.self) { f in Button(fpsText(f)) { model.fpsFilter = f } }
            } label: { filterLabel(model.fpsFilter == 0 ? L("filter.fps") : fpsText(model.fpsFilter), active: model.fpsFilter > 0) }
                .menuStyle(.button).buttonStyle(.plain).menuIndicator(.hidden).fixedSize()
            StarRating(value: model.ratingMin, size: 13) { model.ratingMin = model.ratingMin == $0 ? 0 : $0 }
            ForEach(1...3, id: \.self) { c in
                Circle().fill(labelColors[c]).frame(width: 10, height: 10)
                    .overlay(Circle().stroke(model.colorFilter == c ? Color.white : .clear, lineWidth: 1.5).padding(-3))
                    .contentShape(Rectangle().inset(by: -4)).onTapGesture { model.colorFilter = model.colorFilter == c ? 0 : c }
            }
        }.padding(.trailing, 8)
    }

    @ViewBuilder func col(_ t: String, _ w: CGFloat?) -> some View {
        Text(t.uppercased()).font(.system(size: 10.5)).tracking(0.6).foregroundColor(Socle.subtle)
            .frame(maxWidth: w == nil ? .infinity : w, alignment: .leading).frame(width: w)
    }
}


struct RenameSheet: View {
    @Bindable var model: AppModel
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(L("rename.title")).font(.system(size: 13, weight: .semibold)).foregroundColor(Socle.textStrong)
            TextField("", text: $model.renameTemplate).textFieldStyle(.plain).padding(6).background(Socle.sunken, in: RoundedRectangle(cornerRadius: 4)).font(.system(size: 12))
                .onChange(of: model.renameTemplate) { _, _ in model.updateRenamePreview() }
            Text(L("rename.hint")).font(.system(size: 11)).foregroundColor(Socle.subtle)
            ScrollView {
                VStack(alignment: .leading, spacing: 3) {
                    ForEach(Array(model.renamePreview.enumerated()), id: \.offset) { _, p in
                        HStack(spacing: 8) { Text(p.old).foregroundColor(Socle.muted); Text("→").foregroundColor(Socle.subtle); Text(p.new).foregroundColor(Socle.text) }.font(.system(size: 11)).lineLimit(1)
                    }
                }.frame(maxWidth: .infinity, alignment: .leading)
            }.frame(height: 200).padding(8).background(Socle.sunken, in: RoundedRectangle(cornerRadius: 4))
            HStack { Spacer(); button(L("rename.cancel")) { model.showRename = false }; button(L("rename.apply"), main: true) { model.applyRename() } }
        }.padding(20).frame(width: 560).background(Socle.surface).preferredColorScheme(.dark)
        .onAppear { model.updateRenamePreview() }
    }
}

/// Règle Socle « Haut de la fenêtre » : boutons de fenêtre centrés sur l'axe de la rangée du haut (52 px), à 20 px du bord.
@MainActor enum TrafficLights {
    static let rowHeight: CGFloat = 52
    static func install(_ w: NSWindow) {
        place(w)
        for n in [NSWindow.didResizeNotification, NSWindow.didBecomeKeyNotification, NSWindow.didResignKeyNotification, NSWindow.didExitFullScreenNotification, NSWindow.didEndLiveResizeNotification] {
            NotificationCenter.default.addObserver(forName: n, object: w, queue: .main) { _ in MainActor.assumeIsolated { place(w) } }
        }
    }
    static func place(_ w: NSWindow) {
        let kinds: [NSWindow.ButtonType] = [.closeButton, .miniaturizeButton, .zoomButton]
        let btns = kinds.compactMap { w.standardWindowButton($0) }
        guard btns.count == 3, let bar = btns[0].superview else { return }
        let step = btns[1].frame.minX - btns[0].frame.minX
        let h = btns[0].frame.height
        let y = bar.isFlipped ? rowHeight / 2 - h / 2 : bar.frame.height - rowHeight / 2 - h / 2
        for (i, b) in btns.enumerated() { b.setFrameOrigin(NSPoint(x: 20 + CGFloat(i) * max(step, 20), y: y)) }
    }
    /// Double-clic sur la rangée du haut : même geste que sur une vraie barre de titre, qui lit la préférence
    /// système (Réglages Système > Bureau et Dock > « Double-cliquer sur la barre de titre d'une fenêtre pour »).
    static func zoomOrMinimize() {
        guard let w = NSApp.keyWindow ?? NSApp.mainWindow ?? NSApp.windows.first(where: { $0.isVisible && $0.canBecomeMain }) else { return }
        switch UserDefaults.standard.string(forKey: "AppleActionOnDoubleClick") ?? "Maximize" {
        case "Minimize": w.performMiniaturize(nil)
        case "None": break
        default: w.zoom(nil)
        }
    }
}
