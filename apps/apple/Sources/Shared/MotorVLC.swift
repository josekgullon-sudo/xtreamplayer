import AVFoundation
import Foundation
import UIKit
import VLCKit

/// Reproductor del aparato. AVPlayer no abre MKV, TS suelto ni el audio
/// MP2/AC3/DTS de muchos paneles. El conversor del servidor tampoco vale
/// como camino principal: solo admite cuatro conversiones, guarda todos
/// los segmentos y, al saltar a él, abre una segunda conexión contra un
/// proveedor que a menudo solo permite una. VLC decodifica aquí, con una
/// sola conexión y sin pasar la lista por nuestro VPS.
@MainActor
final class MotorVLC: NSObject, ObservableObject {
    let player = VLCMediaPlayer()
    @Published var fallo: String?
    @Published var reproduciendo = false
    /// VLC no pinta si `drawable` es nil. Esta vista de respaldo cubre el
    /// hueco hasta que SwiftUI entrega la pantalla, y las pruebas unitarias.
    private let lienzo = UIView()

    override init() {
        super.init()
        lienzo.backgroundColor = .black
        player.drawable = lienzo
        player.delegate = self
    }

    func cargar(url: URL, galleta: String?) {
        fallo = nil
        SesionAudio.preparar()
        guard let media = VLCMedia(url: url) else {
            fallo = String(localized: "reproductor.fallo")
            return
        }
        media.addOption(":http-user-agent=VLC/3.0.20 LibVLC/3.0.20")
        #if targetEnvironment(simulator)
        // En este simulador el HAL de audio a veces no arranca y VLC se
        // queda esperando. El dummy deja seguir el reloj y decodificar.
        media.addOption(":aout=dummy")
        #endif
        if let cookie = FormatosReproduccion.galletaPara(url, galleta) {
            media.addOption(":http-header=Cookie: \(cookie)")
        }
        player.media = media
        player.audio?.isMuted = false
        player.audio?.volume = 100
        if player.drawable == nil {
            player.drawable = lienzo
        }
    }

    func reproducir() {
        SesionAudio.preparar()
        player.audio?.isMuted = false
        player.play()
        reproduciendo = true
    }

    func pausar() {
        player.pause()
        reproduciendo = false
    }

    func detener() {
        player.stop()
        reproduciendo = false
    }

    func saltar(a segundo: Double) {
        player.time = VLCTime(int: Int32(max(0, segundo) * 1000))
    }

    var segundoActual: Double {
        Double(player.time.intValue) / 1000
    }

    var duracion: Double {
        Double(player.media?.length.intValue ?? 0) / 1000
    }

    var tieneVideo: Bool { player.hasVideoOut || !player.videoTracks.isEmpty }

    var tieneAudio: Bool {
        if player.audio?.isMuted == true { return false }
        return player.audioTracks.contains { $0.isSelected } || !player.audioTracks.isEmpty
    }

    var codecAudio: String {
        player.audioTracks.first(where: { $0.isSelected })?.codecName()
            ?? player.audioTracks.first?.codecName()
            ?? ""
    }

    func pistasAudio() -> [String] {
        player.audioTracks.enumerated().map { indice, pista in
            pista.trackName.isEmpty ? "Audio \(indice + 1)" : pista.trackName
        }
    }

    func pistasSubtitulos() -> [String] {
        player.textTracks.enumerated().map { indice, pista in
            pista.trackName.isEmpty ? "Subtítulo \(indice + 1)" : pista.trackName
        }
    }

    func elegirAudio(_ indice: Int) {
        guard player.audioTracks.indices.contains(indice) else { return }
        player.audioTracks[indice].isSelected = true
    }

    func elegirSubtitulo(_ indice: Int?) {
        if let indice, player.textTracks.indices.contains(indice) {
            player.textTracks[indice].isSelected = true
        } else {
            player.deselectAllTextTracks()
        }
    }
}

extension MotorVLC: VLCMediaPlayerDelegate {
    nonisolated func mediaPlayerStateChanged(_ newState: VLCMediaPlayerState) {
        Task { @MainActor in
            switch newState {
            case .error:
                self.fallo = String(localized: "reproductor.fallo")
                self.reproduciendo = false
            case .playing:
                self.reproduciendo = true
                self.fallo = nil
            case .paused, .stopped, .stopping:
                self.reproduciendo = false
            default:
                break
            }
        }
    }
}
