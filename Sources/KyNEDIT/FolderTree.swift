import SwiftUI

/// Volume ou dossier de la barre latérale ; les sous-dossiers ne sont lus qu'au premier déploiement, hors du fil principal.
@MainActor @Observable
final class FolderNode: Identifiable {
    nonisolated let url: URL
    let name: String
    var children: [FolderNode]?
    var expanded = false
    nonisolated var id: URL { url }
    init(url: URL, name: String? = nil) { self.url = url; self.name = name ?? url.lastPathComponent }

    func load() async {
        guard children == nil else { return }
        let url = url
        let found = await Task.detached(priority: .userInitiated) { Self.subfolders(of: url) }.value
        if children == nil { children = found.map { FolderNode(url: $0) } }
    }

    nonisolated static func subfolders(of url: URL) -> [URL] {
        let items = (try? FileManager.default.contentsOfDirectory(at: url, includingPropertiesForKeys: [.isDirectoryKey], options: [.skipsHiddenFiles])) ?? []
        return items.filter { (try? $0.resourceValues(forKeys: [.isDirectoryKey]))?.isDirectory == true && !MediaScanner.packages.contains($0.pathExtension.lowercased()) }
            .sorted { $0.lastPathComponent.localizedStandardCompare($1.lastPathComponent) == .orderedAscending }
    }

    /// Déploie l'arbre jusqu'au dossier ouvert (volume au chemin le plus long qui le contient).
    static func reveal(_ target: URL, in roots: [FolderNode]) async {
        let path = target.standardizedFileURL.path
        func contains(_ n: FolderNode) -> Bool { let p = n.url.standardizedFileURL.path; return path == p || path.hasPrefix(p.hasSuffix("/") ? p : p + "/") }
        var node = roots.filter(contains).max { $0.url.path.count < $1.url.path.count }
        while let n = node, n.url.standardizedFileURL.path != path {
            await n.load(); n.expanded = true
            node = n.children?.first(where: contains)
        }
    }
}

struct FolderRow: View {
    let node: FolderNode
    let model: AppModel
    var depth = 0
    private var current: Bool { model.root?.standardizedFileURL.path == node.url.standardizedFileURL.path }

    var body: some View {
        VStack(alignment: .leading, spacing: 1) {
            HStack(spacing: 4) {
                Image(systemName: "chevron.right").font(.system(size: 8, weight: .semibold)).foregroundColor(Socle.subtle)
                    .rotationEffect(.degrees(node.expanded ? 90 : 0)).frame(width: 12, height: 18)
                    .opacity(node.children?.isEmpty == true ? 0 : 1)
                    .contentShape(Rectangle())
                    .onTapGesture { node.expanded.toggle(); if node.expanded { Task { await node.load() } } }
                Text(node.name).font(.system(size: 12)).lineLimit(1).truncationMode(.middle).help(node.url.path)
                Spacer(minLength: 0)
            }
            .foregroundColor(current ? Socle.textStrong : Socle.text)
            .padding(.vertical, 2).padding(.leading, CGFloat(min(depth, 8)) * 10 + 2).padding(.trailing, 6)
            .background(current ? Socle.control : .clear, in: RoundedRectangle(cornerRadius: 4))
            .contentShape(Rectangle()).onTapGesture { model.open(node.url) }
            if node.expanded, let children = node.children {
                ForEach(children) { FolderRow(node: $0, model: model, depth: depth + 1) }
            }
        }
    }
}

struct Sidebar: View {
    let model: AppModel
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 1) {
                    Text(L("sidebar.volumes").uppercased()).font(.system(size: 10.5)).tracking(0.8)
                        .foregroundColor(Socle.subtle).padding(.bottom, 6).padding(.leading, 4)
                    ForEach(model.tree) { FolderRow(node: $0, model: model) }
                }.padding(8)
            }
            Divider().overlay(Socle.border)
            SCheck(title: L("tree.subfolders"), isOn: Binding(get: { model.subfolders }, set: { model.subfolders = $0 }))
                .help(L("tree.subfolders")).padding(.horizontal, 10).padding(.vertical, 6)
        }
        .background(Socle.surface)
    }
}

/// Séparateur que l'on tire pour régler la largeur de la barre latérale.
struct ResizeHandle: View {
    @Binding var width: Double
    let current: Double
    @State private var start: Double?
    var body: some View {
        Rectangle().fill(Socle.border).frame(width: 1)
            .overlay(Color.clear.frame(width: 9).contentShape(Rectangle())
                .onHover { $0 ? NSCursor.resizeLeftRight.push() : NSCursor.pop() }
                .gesture(DragGesture(minimumDistance: 1, coordinateSpace: .global)
                    .onChanged { g in if start == nil { start = current }; width = min(420, max(160, (start ?? current) + g.translation.width)) }
                    .onEnded { _ in start = nil }))
    }
}
