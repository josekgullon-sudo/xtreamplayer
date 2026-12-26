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

    func cargar(url: URL, galleta: String?) {
        fallo = nil
        var cabeceras: [String: String] = [:]
        if let galleta, !galleta.isEmpty {
            // El vale de /api/proxy va atado a la sesión. AVPlayer no siempre
            // reenvía la galleta del almacén compartido, así que se pone aquí.
            cabeceras["Cookie"] = galleta
        }
        let asset = AVURLAsset(url: url, options: cabeceras.isEmpty ? nil : [AVURLAssetHTTPHeaderFieldsKey: cabeceras])
        let item = AVPlayerItem(asset: asset)
        observador = item.observe(\.status, options: [.new]) { [weak self] item, _ in
            Task { @MainActor in
                if item.status == .failed {
                    self?.fallo = item.error?.localizedDescription ?? String(localized: "reproductor.fallo")
                }
            }
        }
        reproductor.replaceCurrentItem(with: item)
    }

    func reproducir() { reproductor.play() }
    func pausar() { reproductor.pause() }

    func saltar(a segundo: Double) {
        let tiempo = CMTime(seconds: segundo, preferredTimescale: 600)
        reproductor.seek(to: tiempo)
    }

    func pistasAudio() -> [String] {
        nombres(de: .audible)
    }

    func pistasSubtitulos() -> [String] {
        nombres(de: .legible)
    }

    func elegirAudio(_ indice: Int) {
        elegir(indice, medio: .audible)
    }

    func elegirSubtitulo(_ indice: Int?) {
        guard let grupo = grupo(.legible) else { return }
        if let indice, grupo.options.indices.contains(indice) {
            reproductor.currentItem?.select(grupo.options[indice], in: grupo)
        } else {
            reproductor.currentItem?.select(nil, in: grupo)
        }
    }

    private func nombres(de medio: AVMediaCharacteristic) -> [String] {
        grupo(medio)?.options.map(\.displayName) ?? []
    }

    private func elegir(_ indice: Int, medio: AVMediaCharacteristic) {
        guard let grupo = grupo(medio), grupo.options.indices.contains(indice) else { return }
        reproductor.currentItem?.select(grupo.options[indice], in: grupo)
    }

    private func grupo(_ medio: AVMediaCharacteristic) -> AVMediaSelectionGroup? {
        reproductor.currentItem?.asset.mediaSelectionGroup(forMediaCharacteristic: medio)
    }
}
