import AVFoundation
import Combine
import Foundation

/// Motor de reproducción. Hoy es AVPlayer; el protocolo deja sitio a VLCKit
/// el día que un MPEG-TS o un MKV no arranque con el reproductor del sistema.
@MainActor
protocol MotorReproductor: AnyObject {
    var reproductor: AVPlayer { get }
    var fallo: String? { get }
    func cargar(url: URL, galleta: String?)
    func reproducir()
    func pausar()
    func saltar(a segundo: Double)
    func pistasAudio() -> [String]
    func pistasSubtitulos() -> [String]
    func elegirAudio(_ indice: Int)
    func elegirSubtitulo(_ indice: Int?)
}

@MainActor
final class MotorAV: ObservableObject, MotorReproductor {
    let reproductor = AVPlayer()
    @Published var fallo: String?
    private var observador: NSKeyValueObservation?
    private var grupoAudio: AVMediaSelectionGroup?
    private var grupoSubtitulos: AVMediaSelectionGroup?

    func cargar(url: URL, galleta: String?) {
        fallo = nil
        grupoAudio = nil
        grupoSubtitulos = nil
        SesionAudio.preparar()
        reproductor.isMuted = false
        reproductor.volume = 1
        var cabeceras: [String: String] = [:]
        if let cookie = FormatosReproduccion.galletaPara(url, galleta) {
            // El vale de /api/proxy va atado a la sesión. AVPlayer no siempre
            // reenvía la galleta del almacén compartido, así que se pone aquí.
            // Solo hacia totalplayer.app: la lista del usuario no debe verla.
            cabeceras["Cookie"] = cookie
        }
        // El mismo User-Agent que la descarga de la lista: hay paneles que
        // cortan el vídeo si el cliente no se presenta como un reproductor.
        cabeceras["User-Agent"] = "VLC/3.0.20 LibVLC/3.0.20"
        // La constante de AVFoundation no está en el SDK de Xcode 16.4;
        // la clave que entiende AVURLAsset es esta cadena.
        let asset = AVURLAsset(
            url: url,
            options: cabeceras.isEmpty ? nil : ["AVURLAssetHTTPHeaderFieldsKey": cabeceras]
        )
        let item = AVPlayerItem(asset: asset)
        observador = item.observe(\AVPlayerItem.status, options: [.new]) { [weak self] observado, _ in
            Task { @MainActor in
                if observado.status == .failed {
                    self?.fallo = observado.error?.localizedDescription ?? String(localized: "reproductor.fallo")
                }
            }
        }
        reproductor.replaceCurrentItem(with: item)
        // Las pistas no están al crear el item: hay que pedirlas al asset.
        // `mediaSelectionGroup` quedó deprecado en iOS 16 y Xcode lo avisa.
        Task { await cargarPistas(de: item) }
    }

    func reproducir() {
        SesionAudio.preparar()
        reproductor.isMuted = false
        reproductor.volume = 1
        reproductor.play()
    }

    /// HLS a veces dice que puede reproducirse y no enseña pistas hasta
    /// que arranca. Si hay imagen y ninguna pista de audio, el canal se
    /// oye mudo: MP2 y AC3 de muchos paneles no los saca AVPlayer.
    func tieneAudio() -> Bool {
        guard let item = reproductor.currentItem else { return false }
        return item.tracks.contains { $0.assetTrack?.mediaType == .audio && $0.isEnabled }
    }

    func tieneVideo() -> Bool {
        guard let item = reproductor.currentItem else { return false }
        return item.tracks.contains { $0.assetTrack?.mediaType == .video }
    }
    func pausar() { reproductor.pause() }

    func saltar(a segundo: Double) {
        let tiempo = CMTime(seconds: segundo, preferredTimescale: 600)
        reproductor.seek(to: tiempo)
    }

    func pistasAudio() -> [String] {
        grupoAudio?.options.map(\.displayName) ?? []
    }

    func pistasSubtitulos() -> [String] {
        grupoSubtitulos?.options.map(\.displayName) ?? []
    }

    func elegirAudio(_ indice: Int) {
        guard let grupoAudio, grupoAudio.options.indices.contains(indice) else { return }
        reproductor.currentItem?.select(grupoAudio.options[indice], in: grupoAudio)
    }

    func elegirSubtitulo(_ indice: Int?) {
        guard let grupoSubtitulos else { return }
        if let indice, grupoSubtitulos.options.indices.contains(indice) {
            reproductor.currentItem?.select(grupoSubtitulos.options[indice], in: grupoSubtitulos)
        } else {
            reproductor.currentItem?.select(nil, in: grupoSubtitulos)
        }
    }

    private func cargarPistas(de item: AVPlayerItem) async {
        let asset = item.asset
        grupoAudio = try? await asset.loadMediaSelectionGroup(for: .audible)
        grupoSubtitulos = try? await asset.loadMediaSelectionGroup(for: .legible)
    }
}
