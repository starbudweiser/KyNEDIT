import SwiftUI
import AppKit

/// Cadence avec l'unité de la langue (« i/s », « fps », « f/s »).
func fpsText(_ f: Double) -> String {
    var t = String(format: "%.3f", f)
    while t.hasSuffix("0") { t.removeLast() }
    if t.hasSuffix(".") { t.removeLast() }
    return t + " " + L("unit.fps")
}

func formatDuration(_ s: Double) -> String {
    let t = Int(s.rounded()); let h = t / 3600, m = (t % 3600) / 60, sec = t % 60
    return h > 0 ? String(format: "%d:%02d:%02d", h, m, sec) : String(format: "%d:%02d", m, sec)
}

func formatInfo(_ i: MediaInfo) -> String {
    var parts: [String] = []
    if i.width > 0 { parts.append("\(i.width)×\(i.height)") }
    if i.fps > 0 { parts.append(fpsText(i.fps)) }
    return parts.joined(separator: " · ")
}

/// Paramètres de la grille adaptative, partagés avec AppModel.gridColumns (même formule que l'algorithme
/// `.adaptive` de LazyVGrid) pour que haut/bas en vue grille saute exactement d'une rangée réelle.
enum ClipGridLayout {
    static let minWidth: CGFloat = 170
    static let maxWidth: CGFloat = 260
    static let spacing: CGFloat = 12
    static let padding: CGFloat = 16
    static func columns(for width: CGFloat) -> Int {
        let available = width - 2 * padding
        guard available > 0 else { return 1 }
        return max(1, Int((available + spacing) / (minWidth + spacing)))
    }
}

struct ClipGrid: View {
    let model: AppModel
    var body: some View {
        ScrollView {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: ClipGridLayout.minWidth, maximum: ClipGridLayout.maxWidth), spacing: ClipGridLayout.spacing)], spacing: ClipGridLayout.spacing) {
                ForEach(model.clips) { c in ClipCard(clip: c, service: model.thumbs, selected: model.selection.contains(c.path), meta: model.meta[c.path])
                    .gesture(TapGesture(count: 2).onEnded { model.openFullScreen(c) }.exclusively(before: TapGesture(count: 1).onEnded { model.click(c) }))
                    .clipMenu(c, model) }
            }.padding(ClipGridLayout.padding)
        }
    }
}

struct ClipCard: View {
    let clip: Clip
    let service: ThumbService
    var selected = false
    var meta: ClipMeta?
    @State private var loaded: Loaded?
    @State private var scrub = HoverScrub()
    @State private var hoverWidth: CGFloat = 200
    private var line1: String { loaded?.info.map { formatInfo($0) } ?? "" }
    private var line2: String { loaded?.info?.codec ?? "" }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ZStack(alignment: .bottomTrailing) {
                Rectangle().fill(Color(hex: 0x2A2A2A)).aspectRatio(16.0 / 9.0, contentMode: .fit)
                    .overlay {
                        if let cg = scrub.image {
                            Image(decorative: cg, scale: 1).resizable().scaledToFill()
                        } else if let d = loaded?.jpeg, let img = NSImage(data: d) {
                            Image(nsImage: img).resizable().scaledToFill()
                        } else if loaded != nil {
                            Text(clip.ext.uppercased()).font(.system(size: 13, weight: .semibold)).foregroundColor(Socle.subtle)
                        }
                    }.clipped()
                    // Ligne rouge de survol façon DaVinci : indique où dans le clip la vignette affichée a été prise.
                    .overlay {
                        if scrub.image != nil {
                            GeometryReader { g in
                                Rectangle().fill(Color.red).frame(width: 2).position(x: g.size.width * scrub.fraction, y: g.size.height / 2)
                            }
                        }
                    }
                    .onContinuousHover { phase in
                        switch phase {
                        case .active(let p): if let d = loaded?.info?.duration { scrub.move(clip: clip, duration: d, fraction: p.x / hoverWidth) }
                        case .ended: scrub.end()
                        }
                    }
                    .background(GeometryReader { g in Color.clear.onAppear { hoverWidth = g.size.width }.onChange(of: g.size.width) { _, w in hoverWidth = w } })
                if clip.isRaw {
                    Text(L("raw.badge")).font(.system(size: 10, weight: .semibold)).foregroundColor(.white)
                        .padding(.horizontal, 5).padding(.vertical, 1).background(Color(hex: 0x0369A1), in: RoundedRectangle(cornerRadius: 3))
                        .padding(5).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
                }
                if let m = meta, m.rating > 0 || m.color > 0 {
                    HStack(spacing: 4) {
                        if m.color > 0 { Circle().fill(labelColors[m.color]).frame(width: 8, height: 8) }
                        if m.rating > 0 { Text(String(repeating: "★", count: m.rating)).font(.system(size: 10)).foregroundColor(Socle.action) }
                    }
                    .padding(.horizontal, 5).padding(.vertical, 2).background(.black.opacity(0.7), in: RoundedRectangle(cornerRadius: 3))
                    .padding(5).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                }
                if let i = loaded?.info, i.duration > 0 {
                    Text(formatDuration(i.duration)).font(.system(size: 10).monospacedDigit()).foregroundColor(.white)
                        .padding(.horizontal, 5).padding(.vertical, 1).background(.black.opacity(0.7), in: RoundedRectangle(cornerRadius: 3))
                        .padding(5)
                }
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(clip.name).font(.system(size: 12)).foregroundColor(Socle.textStrong).lineLimit(1)
                Text(line1.nonEmpty ?? " ").font(.system(size: 11)).foregroundColor(Socle.subtle).lineLimit(1)
                Text(line2.nonEmpty ?? " ").font(.system(size: 11)).foregroundColor(Socle.subtle).lineLimit(1)
            }.padding(.horizontal, 8).padding(.vertical, 6)
        }
        .background(Socle.surface, in: RoundedRectangle(cornerRadius: 6))
        .clipShape(RoundedRectangle(cornerRadius: 6))
        .overlay(RoundedRectangle(cornerRadius: 6).stroke(selected ? Color(hex: 0x0EA5E9) : .clear, lineWidth: 2))
        .task(id: clip.path) { loaded = await service.load(clip) }
    }
}

extension String { var nonEmpty: String? { isEmpty ? nil : self } }
