import SwiftUI
import Foundation

/// Un nœud du volet latéral : volume ou sous-dossier, dont les enfants ne sont lus que lors du premier déploiement.
@MainActor @Observable
final class FolderTreeNode {
    let url: URL
    let displayName: String   // nom du volume pour une racine (peut différer de son dernier composant de chemin), sinon nom du dossier
    var children: [FolderTreeNode]?   // nil = pas encore lu
    /// Sur le nœud (pas une @State locale à la ligne) : « Ouvrir un dossier » peut ainsi déployer l'arbre jusqu'à lui.
    var expanded = false
    /// Calculé une seule fois, au premier affichage de la ligne : dit si le triangle de déploiement a un sens,
    /// sans attendre un clic (donc sans lire tout le contenu du dossier comme le ferait loadChildrenIfNeeded).
    /// Mis en cache à la main (pas `lazy`, qui ne se génère pas bien dans une classe @Observable).
    @ObservationIgnored private var _hasSubfolders: Bool?
    var hasSubfolders: Bool {
        if let v = _hasSubfolders { return v }
        let items = (try? FileManager.default.contentsOfDirectory(at: url, includingPropertiesForKeys: [.isDirectoryKey], options: [.skipsHiddenFiles])) ?? []
        let v = items.contains {
            (try? $0.resourceValues(forKeys: [.isDirectoryKey]))?.isDirectory == true && !MediaScanner.packages.contains($0.pathExtension.lowercased())
        }
        _hasSubfolders = v
        return v
    }
    init(url: URL, displayName: String? = nil) {
        self.url = url
        self.displayName = displayName ?? (url.lastPathComponent.isEmpty ? url.path : url.lastPathComponent)
    }

    func loadChildrenIfNeeded() {
        guard children == nil else { return }
        let items = (try? FileManager.default.contentsOfDirectory(at: url, includingPropertiesForKeys: [.isDirectoryKey], options: [.skipsHiddenFiles])) ?? []
        children = items
            .filter { (try? $0.resourceValues(forKeys: [.isDirectoryKey]))?.isDirectory == true }
            .filter { !MediaScanner.packages.contains($0.pathExtension.lowercased()) }
            .sorted { $0.lastPathComponent.localizedStandardCompare($1.lastPathComponent) == .orderedAscending }
            .map { FolderTreeNode(url: $0) }
    }
}

/// Une ligne de l'arbre : triangle de déploiement (lit les enfants à la demande), nom cliquable pour ouvrir ce dossier comme racine.
/// Construite à la main (pas de DisclosureGroup) : l'indentation est entièrement la nôtre, modeste à chaque niveau, pour que le nom
/// reste lisible même profondément imbriqué (DisclosureGroup ajoute sa propre indentation, qui s'additionnait à la nôtre).
struct FolderRow: View {
    let node: FolderTreeNode
    let model: AppModel
    var depth: Int = 0
    private static let indentStep: CGFloat = 10

    private var isCurrent: Bool { model.root?.standardizedFileURL.path == node.url.standardizedFileURL.path }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 4) {
                if node.hasSubfolders {
                    Image(systemName: "chevron.right").font(.system(size: 8.5, weight: .semibold)).foregroundColor(Socle.subtle)
                        .rotationEffect(.degrees(node.expanded ? 90 : 0)).frame(width: 9)
                        .contentShape(Rectangle().inset(by: -3))
                        .onTapGesture { node.expanded.toggle(); if node.expanded { node.loadChildrenIfNeeded() } }
                } else {
                    Color.clear.frame(width: 9)
                }
                Image(systemName: "folder").font(.system(size: 10.5)).foregroundColor(Socle.subtle)
                Text(node.displayName).font(.system(size: 12)).lineLimit(1)
            }
            .foregroundColor(isCurrent ? Socle.textStrong : Socle.text)
            .padding(.leading, CGFloat(depth) * Self.indentStep).padding(.trailing, 6).padding(.vertical, 2)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(isCurrent ? Socle.control : .clear, in: RoundedRectangle(cornerRadius: 4))
            .contentShape(Rectangle())
            .onTapGesture { model.open(node.url) }

            if node.expanded, let children = node.children {
                ForEach(children, id: \.url) { child in FolderRow(node: child, model: model, depth: depth + 1) }
            }
        }
    }
}
