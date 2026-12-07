import SwiftUI
import AppKit

@main
struct KyNEDITApp: App {
    // Au niveau de l'App (et non plus de ContentView) pour que les commandes du menu ci-dessous — qui s'exécutent
    // hors de la hiérarchie de ContentView — puissent y accéder directement, sans passer par une FocusedValue.
    @State private var model = AppModel()
    init() { HeadlessConvert.startIfRequested(); Snapshot.startIfRequested() }
    var body: some Scene {
        WindowGroup {
            ContentView(model: model)
                // minWidth : 140 (largeur plancher du panneau de dossiers, voir ContentView) + 6 (poignée) + 1200
                // (marge de sécurité contre le rognage AppKit, même commentaire) — sous ce total, même la poignée
                // tirée à son minimum ne suffit plus à garder assez de place à droite, et le panneau du lecteur
                // (même rangée que l'inspecteur) peut se faire rogner son bouton de fermeture.
                .frame(minWidth: 1346, maxWidth: .infinity, minHeight: 640, maxHeight: .infinity)
                .preferredColorScheme(.dark)
        }
        .windowStyle(.hiddenTitleBar)
        .defaultSize(width: 1466, height: 1030)
        .commands {
            CommandGroup(replacing: .appInfo) {
                Button(L("about.menu")) { AboutWindow.show() }
                Button(L("legal.menu")) { LegalWindow.show() }
            }
            // Finder range « Mettre à la corbeille » dans le menu Fichier ; on fait pareil plutôt que dans Édition.
            CommandGroup(after: .newItem) {
                Button(L("menu.delete")) { model.requestDelete() }
                    .keyboardShortcut(.delete, modifiers: .command)
                    .disabled(!model.canDelete)
            }
            CommandGroup(after: .toolbar) {
                Button(L("menu.openFullScreen")) { model.openSelectedFullScreen() }
                    .keyboardShortcut("f", modifiers: .command)
                    .disabled(model.selected == nil || model.fullScreen)
            }
        }
    }
}
