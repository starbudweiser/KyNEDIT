import SwiftUI
import AVFoundation

/// Défilement au survol : la position horizontale du pointeur sur la vignette choisit l'image affichée.
/// Images extraites à la demande (petite taille), mises en cache par tranche de 1/40 de la durée.
/// Le RAW (BRAW, R3D) passe par le décodeur du fabricant, une seule image décodée à la fois.
@MainActor @Observable
final class HoverScrub {
    private(set) var image: CGImage?
    private(set) var fraction: Double = 0
    private final class Gen: @unchecked Sendable { let g: AVAssetImageGenerator; init(_ g: AVAssetImageGenerator) { self.g = g } }
    private var generator: Gen?
    private var raw: RawDecoder?
    private var rawBusy = false
    private var wanted: Int?
    private var cache: [Int: CGImage] = [:]
    private var task: Task<Void, Never>?
    private let steps = 40

    func move(clip: Clip, duration: Double, fraction f: Double) {
        guard clip.kind == .video, clip.isRaw ? clip.rawDecodable : duration > 0 else { return }
        fraction = min(max(f, 0), 1)
        let bucket = min(steps - 1, Int(fraction * Double(steps)))
        if let c = cache[bucket] { image = c; wanted = nil; return }
        if clip.isRaw { wanted = bucket; if !rawBusy { chaseRaw(clip.path) }; return }
        if generator == nil {
            let g = AVAssetImageGenerator(asset: AVURLAsset(url: URL(fileURLWithPath: clip.path)))
            g.appliesPreferredTrackTransform = true
            g.maximumSize = CGSize(width: 480, height: 480)
            g.requestedTimeToleranceBefore = .positiveInfinity
            g.requestedTimeToleranceAfter = .positiveInfinity
            generator = Gen(g)
        }
        guard let gen = generator else { return }
        task?.cancel()
        task = Task {
            let t = CMTime(seconds: duration * (Double(bucket) + 0.5) / Double(steps), preferredTimescale: 600)
            if let img = try? await gen.g.image(at: t).image, !Task.isCancelled { cache[bucket] = img; image = img }
        }
    }

    private func chaseRaw(_ path: String) {
        guard let bucket = wanted else { return }
        wanted = nil; rawBusy = true
        let open = raw, steps = steps
        Task {
            let r: (RawDecoder?, CGImage?) = await withCheckedContinuation { c in
                DispatchQueue.global(qos: .userInitiated).async {
                    guard let d = open ?? Raw.open(path), d.frameCount > 0 else { c.resume(returning: (nil, nil)); return }
                    let frame = min(d.frameCount - 1, Int(Double(d.frameCount) * (Double(bucket) + 0.5) / Double(steps)))
                    c.resume(returning: (d, d.cgImage(frame, scale: 3)))
                }
            }
            rawBusy = false; raw = r.0
            if let img = r.1 { cache[bucket] = img; if hovering { image = img } }
            if wanted != nil { chaseRaw(path) } else if !hovering { raw = nil }
        }
        hovering = true
    }
    private var hovering = false

    func end() { hovering = false; wanted = nil; if !rawBusy { raw = nil }; task?.cancel(); generator?.g.cancelAllCGImageGeneration(); image = nil }
}
