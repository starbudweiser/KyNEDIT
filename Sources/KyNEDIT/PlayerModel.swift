import SwiftUI
import AVFoundation
import CoreImage

/// Niveau de zoom de la visionneuse (barre d'outils façon Kyno) : partagé entre le lecteur de l'explorateur
/// et le plein écran, pour que l'un retrouve le zoom choisi dans l'autre.
enum ZoomLevel: Equatable {
    case fit
    case percent(Int)
}

/// Damier d'alerte façon moniteur de diffusion : simple LUT 3D qui laisse l'image intacte sauf les pixels presque
/// blancs (hautes lumières écrêtées), marqués en rouge plein — pour les repérer sans avoir à les chercher à l'œil.
enum ZebraFilter {
    static let dimension = 17
    static let data: Data = {
        let n = dimension
        var d = [Float](repeating: 0, count: n * n * n * 4)
        var i = 0
        for b in 0..<n {
            for g in 0..<n {
                for r in 0..<n {
                    let rf = Float(r) / Float(n - 1), gf = Float(g) / Float(n - 1), bf = Float(b) / Float(n - 1)
                    if max(rf, max(gf, bf)) > 0.9 {
                        d[i] = 1; d[i + 1] = 0; d[i + 2] = 0; d[i + 3] = 1
                    } else {
                        d[i] = rf; d[i + 1] = gf; d[i + 2] = bf; d[i + 3] = 1
                    }
                    i += 4
                }
            }
        }
        return d.withUnsafeBufferPointer { Data(buffer: $0) }
    }()
}

@MainActor @Observable
final class PlayerModel {
    let player = AVPlayer()
    var clip: Clip?
    var duration = 0.0
    var time = 0.0
    var rate: Float = 0
    var fps = 25.0
    var playable = true
    var markIn: Double?
    var markOut: Double?
    var markers: [Marker] = []
    var subclips: [Subclip] = []
    var lutName: String?
    private(set) var lutURL: URL?
    /// Le LUT choisi reste mémorisé même désactivé : le bouton bascule l'un sans oublier l'autre (comportement Kyno).
    private(set) var lutEnabled = false
    /// Clip Blackmagic RAW : images décodées une à une par le SDK (AVPlayer ne lit pas ce format).
    var usesBRAW = false
    var brawImage: CGImage?
    var zoom: ZoomLevel = .fit
    /// Pourcentage réellement affiché par le zoom « Ajuster », façon Kyno (« Fit 40% ») : recalculé par ClipSurface,
    /// qui seule connaît à la fois la taille native (pixels) et la taille disponible à l'écran (points).
    var fitPercent: Int?
    /// Rotation et miroir (façon Kyno) : correction d'affichage propre au clip en cours, oubliée à l'ouverture du suivant.
    var rotation = 0
    var flipH = false
    var flipV = false
    /// Filtres de confort (façon Kyno) : préférences de visionnage qui restent actives en changeant de clip, à la différence de la rotation.
    var zebraEnabled = false { didSet { updateComposition() } }
    var widescreenEnabled = false
    /// Incrémenté à chaque ouverture de clip ou raccourci traité : la visionneuse plein écran s'en sert pour reposter ses commandes visibles.
    var activityTick = 0
    private var braw: RawDecoder?
    private var brawTask: Task<Void, Never>?
    private var playLoop: Task<Void, Never>?
    private var observer: Any?
    private(set) var scrubbing = false
    private var seekBusy = false
    private var pendingSeek: Double?
    private let catalog: Catalog
    private var lutCube: (size: Int, data: Data)?
    /// CIContext est thread-safe : partagé pour appliquer la LUT aux images BRAW décodées hors du fil principal.
    private static let ciContext = CIContext()

    init(catalog: Catalog) {
        self.catalog = catalog
        player.automaticallyWaitsToMinimizeStalling = false
        observer = player.addPeriodicTimeObserver(forInterval: CMTime(value: 1, timescale: 30), queue: .main) { [weak self] t in
            MainActor.assumeIsolated {
                guard let self else { return }
                if !self.scrubbing { self.time = t.seconds.isFinite ? t.seconds : 0 }   // pendant un glissement, la tête suit le pointeur, pas le lecteur
                self.rate = self.player.rate
            }
        }
    }

    func open(_ clip: Clip, info: MediaInfo?) async {
        player.pause()
        self.clip = clip; time = 0; rate = 0; markIn = nil; markOut = nil; activityTick += 1; zoom = .fit
        rotation = 0; flipH = false; flipV = false
        fps = (info?.fps ?? 0) > 0 ? info!.fps : 25
        duration = info?.duration ?? 0
        brawTask?.cancel(); playLoop?.cancel(); braw = nil; brawImage = nil; usesBRAW = false
        if clip.rawDecodable, let handle = Raw.open(clip.path) {
            braw = handle; usesBRAW = true; playable = true
            fps = handle.fps > 0 ? handle.fps : 25; duration = handle.duration
            player.replaceCurrentItem(with: nil)
            markers = await catalog.markers(path: clip.path); subclips = await catalog.subclips(path: clip.path)
            showBRAWFrame(at: 0)
            return
        }
        let asset = AVURLAsset(url: URL(fileURLWithPath: clip.path))
        playable = (try? await asset.load(.isPlayable)) ?? false
        player.replaceCurrentItem(with: playable ? AVPlayerItem(asset: asset) : nil)
        updateComposition()
        markers = await catalog.markers(path: clip.path)
        subclips = await catalog.subclips(path: clip.path)
    }

    func close() { player.pause(); playLoop?.cancel(); brawTask?.cancel(); braw = nil; usesBRAW = false; player.replaceCurrentItem(with: nil); clip = nil }

    // MARK: lecture
    func togglePlay() { rate != 0 ? pause() : play(1) }
    func pause() { player.pause(); rate = 0; playLoop?.cancel() }
    func play(_ r: Float) {
        guard usesBRAW else { player.rate = r; rate = r; return }
        rate = r; playLoop?.cancel()
        let wall0 = Date(), t0 = time, speed = Double(r)
        playLoop = Task { [weak self] in
            // Lecture BRAW : l'image affichée suit l'horloge ; si le décodage est plus lent, des images sont sautées.
            while let self, !Task.isCancelled, self.rate != 0 {
                let t = t0 + Date().timeIntervalSince(wall0) * speed
                if t < 0 || t > self.duration { self.pause(); self.time = max(0, min(self.duration, t)); break }
                self.time = t
                await self.decodeBRAW(at: t)
            }
        }
    }
    /// L : avance d'une image ; J : recule d'une image ; K/Espace : lecture/pause.
    func faster() { play(rate >= 1 ? min(rate * 2, 8) : 1) }
    func reverse() { play(rate <= -1 ? max(rate * 2, -8) : -1) }
    func step(_ frames: Int) { pause(); seek(time + Double(frames) / fps) }
    private func brawIndex(_ t: Double) -> Int { max(0, min((braw?.frameCount ?? 1) - 1, Int((t * fps).rounded(.down)))) }

    /// Décode (hors du fil principal) l'image BRAW à l'instant `t`, lui applique la LUT active s'il y en a une, et l'affiche.
    private func decodeBRAW(at t: Double) async {
        guard let handle = braw else { return }
        let index = brawIndex(t), cube = lutEnabled ? lutCube : nil, zebra = zebraEnabled
        let image: CGImage? = await withCheckedContinuation { c in
            DispatchQueue.global(qos: .userInitiated).async {
                guard let raw = handle.cgImage(index, scale: 2) else { c.resume(returning: nil); return }
                guard cube != nil || zebra else { c.resume(returning: raw); return }
                let base = CIImage(cgImage: raw)
                var graded = base
                if let cube {
                    let space = CGColorSpace(name: CGColorSpace.sRGB)!
                    graded = graded.applyingFilter("CIColorCubeWithColorSpace", parameters: [
                        "inputCubeDimension": cube.size, "inputCubeData": cube.data, "inputColorSpace": space])
                }
                if zebra {
                    graded = graded.applyingFilter("CIColorCube", parameters: [
                        "inputCubeDimension": ZebraFilter.dimension, "inputCubeData": ZebraFilter.data])
                }
                graded = graded.cropped(to: base.extent)
                c.resume(returning: Self.ciContext.createCGImage(graded, from: base.extent) ?? raw)
            }
        }
        if let image, braw === handle { brawImage = image }
    }

    private func showBRAWFrame(at t: Double) {
        brawTask?.cancel()
        brawTask = Task { [weak self] in await self?.decodeBRAW(at: t) }
    }

    /// Glissement sur la ligne de temps : la tête suit le pointeur tout de suite ; le lecteur rejoint la dernière position demandée
    /// (une seule recherche à la fois, sur les images clés : rapide même en GOP long), puis `endScrub` règle l'image exacte.
    func scrub(_ t: Double) {
        let c = max(0, min(t, duration > 0 ? duration : t))
        if !scrubbing { scrubbing = true; if rate != 0 { pause() } }
        time = c
        if usesBRAW { showBRAWFrame(at: c); return }
        pendingSeek = c
        if !seekBusy { chase() }
    }

    private func chase() {
        guard let t = pendingSeek else { return }
        pendingSeek = nil; seekBusy = true
        player.seek(to: CMTime(seconds: t, preferredTimescale: 600), toleranceBefore: .positiveInfinity, toleranceAfter: .positiveInfinity) { [weak self] _ in
            DispatchQueue.main.async { MainActor.assumeIsolated { guard let self else { return }; self.seekBusy = false; if self.pendingSeek != nil { self.chase() } } }
        }
    }

    func endScrub() {
        guard scrubbing else { return }
        scrubbing = false; pendingSeek = nil
        if !usesBRAW { player.seek(to: CMTime(seconds: time, preferredTimescale: 600), toleranceBefore: .zero, toleranceAfter: .zero) }
    }

    func seek(_ t: Double) {
        let c = max(0, min(t, duration > 0 ? duration : t))
        time = c
        if usesBRAW { showBRAWFrame(at: c); return }
        player.seek(to: CMTime(seconds: c, preferredTimescale: 600), toleranceBefore: .zero, toleranceAfter: .zero)
    }

    /// Code temps sans les heures quand elles sont à zéro (listes étroites).
    static func shortTimecode(_ t: Double, fps: Double) -> String { let s = timecode(t, fps: fps); return s.hasPrefix("00:") ? String(s.dropFirst(3)) : s }

    var timecode: String { Self.timecode(time, fps: fps) }
    static func timecode(_ t: Double, fps: Double) -> String {
        let f = max(1, Int(fps.rounded()))
        let total = Int((t * Double(f)).rounded())
        let fr = total % f, s = (total / f) % 60, m = (total / f / 60) % 60, h = total / f / 3600
        return String(format: "%02d:%02d:%02d:%02d", h, m, s, fr)
    }

    /// Raccourcis du lecteur. Retourne true si la touche est traitée.
    /// Avance/recul image par image : exclusivement J/L (plus les flèches gauche/droite, réservées à la
    /// navigation entre clips - voir AppModel.installKeyMonitor).
    func handleKey(chars: String, shift: Bool) -> Bool {
        guard clip != nil else { return false }
        activityTick += 1
        switch chars.lowercased() {
        case " ", "k": togglePlay()
        case "j": step(shift ? -10 : -1)
        case "l": step(shift ? 10 : 1)
        case "i": markIn = time
        case "o": markOut = time
        case "m": addMarker()
        default: return false
        }
        return true
    }

    // MARK: marqueurs et sous-clips
    func addMarker() {
        guard let path = clip?.path else { return }
        let label = L("player.markername", markers.count + 1), t = time, catalog = catalog
        Task { let m = await catalog.addMarker(path: path, time: t, label: label); markers.append(m); markers.sort { $0.time < $1.time } }
    }
    func removeMarker(_ m: Marker) { markers.removeAll { $0.id == m.id }; let c = catalog; Task { await c.deleteMarker(id: m.id) } }

    func addSubclip() {
        guard let path = clip?.path else { return }
        let a = markIn ?? 0, b = markOut ?? duration
        guard b > a else { return }
        let name = L("player.subclipname", subclips.count + 1), catalog = catalog
        Task { let s = await catalog.addSubclip(path: path, tin: a, tout: b, name: name); subclips.append(s); subclips.sort { $0.tin < $1.tin } }
    }
    func removeSubclip(_ s: Subclip) { subclips.removeAll { $0.id == s.id }; let c = catalog; Task { await c.deleteSubclip(id: s.id) } }

    // MARK: LUT .cube
    /// Choisit (ou efface, avec `nil`) le LUT : l'active aussitôt.
    func applyLUT(_ url: URL?) {
        lutURL = url; lutName = url?.deletingPathExtension().lastPathComponent
        guard let url, let cube = Self.parseCube(url) else {
            lutCube = nil; lutEnabled = false
            if url != nil { lutURL = nil; lutName = nil }
            updateComposition()
            return
        }
        lutCube = cube; lutEnabled = true
        updateComposition()
    }

    /// Bascule le LUT déjà choisi sans l'oublier (symbole à côté du nom du LUT, comportement Kyno).
    func toggleLUT() {
        guard lutURL != nil else { return }
        lutEnabled.toggle()
        updateComposition()
    }

    /// Applique (ou retire) le rendu du LUT actif sur le flux en cours : AVPlayer via une composition vidéo, BRAW en redessinant l'image affichée.
    private func updateComposition() {
        if let item = player.currentItem {
            let cube = lutEnabled ? lutCube : nil, zebra = zebraEnabled
            if cube != nil || zebra {
                let space = CGColorSpace(name: CGColorSpace.sRGB)!
                item.videoComposition = AVVideoComposition(asset: item.asset, applyingCIFiltersWithHandler: { request in
                    var img = request.sourceImage.clampedToExtent()
                    if let cube {
                        img = img.applyingFilter("CIColorCubeWithColorSpace", parameters: [
                            "inputCubeDimension": cube.size, "inputCubeData": cube.data, "inputColorSpace": space])
                    }
                    if zebra {
                        img = img.applyingFilter("CIColorCube", parameters: [
                            "inputCubeDimension": ZebraFilter.dimension, "inputCubeData": ZebraFilter.data])
                    }
                    request.finish(with: img.cropped(to: request.sourceImage.extent), context: nil)
                })
            } else {
                item.videoComposition = nil
            }
        }
        if usesBRAW { showBRAWFrame(at: time) }   // redessine l'image déjà affichée avec (ou sans) la LUT/le zebra
    }

    /// Lit un fichier .cube 3D : (taille, données RGBA flottantes).
    nonisolated static func parseCube(_ url: URL) -> (size: Int, data: Data)? {
        guard let text = try? String(contentsOf: url, encoding: .utf8) else { return nil }
        var size = 0; var floats: [Float] = []
        for line in text.split(whereSeparator: \.isNewline) {
            let l = line.trimmingCharacters(in: .whitespaces)
            if l.isEmpty || l.hasPrefix("#") { continue }
            if l.hasPrefix("LUT_3D_SIZE") { size = Int(l.split(separator: " ").last ?? "") ?? 0; continue }
            let p = l.split(whereSeparator: { $0 == " " || $0 == "\t" }).compactMap { Float($0) }
            if p.count == 3 { floats += [p[0], p[1], p[2], 1] }
        }
        guard size > 1, floats.count == size * size * size * 4 else { return nil }
        return (size, floats.withUnsafeBufferPointer { Data(buffer: $0) })
    }
}
