import AVFoundation
import Foundation

/// AVPlayer no abre MKV, AVI ni MPEG-TS suelto. La web y Android sí: la web
/// pasa por el conversor de totalplayer.app y Android usa ExoPlayer. Sin
/// este apaño, Cine y Series de un panel real se quedan en «no se puede
/// abrir», que es lo que se vio en la compilación 14.
enum FormatosReproduccion {
    static let noNativos: Set<String> = ["mkv", "avi", "wmv", "flv", "ts", "m2ts", "mpg", "mpeg"]

    static func extensionDe(_ url: URL, ext: String) -> String {
        let limpia = ext.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if !limpia.isEmpty { return limpia }
        return url.pathExtension.lowercased()
    }

    static func necesitaConversor(_ url: URL, ext: String) -> Bool {
        noNativos.contains(extensionDe(url, ext: ext))
    }

    /// El conversor ya existe en el servidor: reenvuelve a HLS y pasa el
    /// audio a AAC. No hace falta desplegar nada nuevo para usarlo.
    static func urlConversor(vale: String, recodificar: Bool = false) -> URL? {
        var partes = URLComponents(url: ClienteCasa.casa.appendingPathComponent("api/remux"), resolvingAgainstBaseURL: false)
        var items = [URLQueryItem(name: "v", value: vale)]
        if recodificar { items.append(URLQueryItem(name: "transcodificar", value: "1")) }
        partes?.queryItems = items
        return partes?.url
    }
}

/// Sin categoría `.playback`, iOS deja la sesión en SoloAmbient y el
/// interruptor de silencio del iPhone apaga el audio. La imagen del canal
/// sigue: por eso en la compilación 14 se veía el directo mudo.
enum SesionAudio {
    static func preparar() {
        let sesion = AVAudioSession.sharedInstance()
        do {
            try sesion.setCategory(.playback, mode: .moviePlayback)
            try sesion.setActive(true)
        } catch {
            /* Si el sistema no deja activar la sesión, el reproductor
               sigue: peor es no intentar oír nada. */
        }
    }
}
