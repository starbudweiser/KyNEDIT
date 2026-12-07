import SwiftUI
import AVFoundation

/// Défilement au survol : la position horizontale du pointeur sur la vignette choisit l'image affichée.
/// Images extraites à la demande (image clé la plus proche, petite taille), mises en cache par tranche d'environ
/// 0,5 s de la durée (proportionnel, pas un nombre fixe de tranches, pour rester fin sur les clips courts
/// comme longs), avec un plafond pour ne pas multiplier les décodages sur un clip très long.
/// Marche aussi pour le RAW caméra (BRAW, R3D) via son propre décodeur, à la place d'AVFoundation qui ne sait pas le lire.
@MainActor @Observable
final class HoverScrub {
    private(set) var image: CGImage?
    private(set) var fraction: Double = 0
    private final class Gen: @unchecked Sendable { let g: AVAssetImageGenerator; init(_ g: AVAssetImageGenerator) { self.g = g } }
    private var generator: Gen?
    private var rawDecoder: RawDecoder?
    private var cache: [Int: CGImage] = [:]
    private var task: Task<Void, Never>?

    private func steps(for duration: Double) -> Int { max(1, min(400, Int(duration / 0.5))) }

    func move(clip: Clip, duration: Double, fraction f: Double) {
        guard clip.kind == .video else { return }
        fraction = min(max(f, 0), 1)
        if clip.isRaw { moveRaw(clip, duration: duration) } else { moveVideo(clip, duration: duration) }
    }

    private func moveRaw(_ clip: Clip, duration: Double) {
        guard clip.rawDecodable else { return }
        let steps = steps(for: duration)
        let bucket = min(steps - 1, Int(fraction * Double(steps)))
        if let c = cache[bucket] { image = c; return }
        if rawDecoder == nil { rawDecoder = Raw.open(clip.path) }
        guard let decoder = rawDecoder, decoder.frameCount > 0 else { return }
        let frame = min(decoder.frameCount - 1, Int(Double(decoder.frameCount) * fraction))
        task?.cancel()
        task = Task {
            let img = await Task.detached(priority: .userInitiated) { decoder.cgImage(frame, scale: 3) }.value
            if !Task.isCancelled, let img { cache[bucket] = img; image = img }
        }
    }

    private func moveVideo(_ clip: Clip, duration: Double) {
        guard duration > 0 else { return }
        let steps = steps(for: duration)
        let bucket = min(steps - 1, Int(fraction * Double(steps)))
        if let c = cache[bucket] { image = c; return }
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

    func end() { task?.cancel(); generator?.g.cancelAllCGImageGeneration(); image = nil }
}
