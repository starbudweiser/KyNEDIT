import Foundation

/// Un LUT (.cube) ou un dossier de catégorie, tels qu'organisés par DaVinci Resolve.
struct LUTNode: Identifiable {
    let id = UUID()
    let name: String
    let url: URL?          // nil pour un dossier
    let children: [LUTNode]
    var isFolder: Bool { url == nil }
}

/// Détecte les LUT installés par DaVinci Resolve (dossier système, et celui de l'utilisateur s'il existe).
enum LUTLibrary {
    static let searchPaths: [URL] = [
        URL(fileURLWithPath: "/Library/Application Support/Blackmagic Design/DaVinci Resolve/LUT"),
        FileManager.default.urls(for: .libraryDirectory, in: .userDomainMask).first?
            .appendingPathComponent("Application Support/Blackmagic Design/DaVinci Resolve/LUT")
    ].compactMap { $0 }

    /// Résultat du parcours, calculé une seule fois (les LUT de Resolve ne changent pas pendant une session).
    static let tree: [LUTNode] = scan()

    /// Parcourt les dossiers connus et renvoie l'arbre des .cube trouvés (dossiers vides omis).
    static func scan() -> [LUTNode] {
        searchPaths.filter { FileManager.default.fileExists(atPath: $0.path) }.flatMap(scanDir)
    }

    private static func scanDir(_ dir: URL) -> [LUTNode] {
        let items = (try? FileManager.default.contentsOfDirectory(at: dir, includingPropertiesForKeys: [.isDirectoryKey], options: [.skipsHiddenFiles])) ?? []
        var files: [LUTNode] = [], folders: [LUTNode] = []
        for item in items.sorted(by: { $0.lastPathComponent.localizedStandardCompare($1.lastPathComponent) == .orderedAscending }) {
            if (try? item.resourceValues(forKeys: [.isDirectoryKey]))?.isDirectory == true {
                let children = scanDir(item)
                if !children.isEmpty { folders.append(LUTNode(name: item.lastPathComponent, url: nil, children: children)) }
            } else if item.pathExtension.lowercased() == "cube" {
                files.append(LUTNode(name: item.deletingPathExtension().lastPathComponent, url: item, children: []))
            }
        }
        return files + folders
    }
}
