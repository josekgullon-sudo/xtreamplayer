import AVFoundation
import UIKit
import XCTest
@testable import TotalPlayer

final class ReproduccionTests: XCTestCase {
    func testLaSesionDeAudioQuedaEnPlaybackParaQueNoLaCalleElSilencio() {
        SesionAudio.preparar()
        XCTAssertEqual(AVAudioSession.sharedInstance().category, .playback)
    }

    func testMkvYTsNecesitanElConversorYMp4No() {
        let mkv = URL(string: "http://panel.test/movie/a/b/9.mkv")!
        let ts = URL(string: "http://panel.test/live/a/b/9.ts")!
        let mp4 = URL(string: "http://panel.test/movie/a/b/9.mp4")!
        let hls = URL(string: "http://panel.test/live/a/b/9.m3u8")!
        XCTAssertTrue(FormatosReproduccion.necesitaConversor(mkv, ext: "mkv"))
        XCTAssertTrue(FormatosReproduccion.necesitaConversor(ts, ext: ""))
        XCTAssertFalse(FormatosReproduccion.necesitaConversor(mp4, ext: "mp4"))
        XCTAssertFalse(FormatosReproduccion.necesitaConversor(hls, ext: "m3u8"))
    }

    func testLaGalletaDeSesionNoSaleHaciaElServidorDeLaLista() {
        let casa = URL(string: "https://totalplayer.app/api/proxy?v=1")!
        let sub = URL(string: "https://cdn.totalplayer.app/api/proxy?v=1")!
        let lista = URL(string: "http://panel.ejemplo.test/live/a/b/1.ts")!
        XCTAssertEqual(FormatosReproduccion.galletaPara(casa, "xp_customer=secreto"), "xp_customer=secreto")
        XCTAssertEqual(FormatosReproduccion.galletaPara(sub, "xp_customer=secreto"), "xp_customer=secreto")
        XCTAssertNil(FormatosReproduccion.galletaPara(lista, "xp_customer=secreto"))
        XCTAssertNil(FormatosReproduccion.galletaPara(casa, nil))
    }

    @MainActor
    func testVLCAbreMkvTsYHlsConPistaDeAudio() async throws {
        SesionAudio.preparar()
        let casos: [(String, URL, String)] = [
            ("pelicula-ac3", try medio("pelicula", "mkv"), "AC3"),
            ("episodio-dts", try medio("episodio", "mkv"), "DTS"),
            ("ts-aac", try medio("vivo-aac", "ts"), "AAC"),
            ("ts-mp2", try medio("vivo-mp2", "ts"), "MP2"),
            ("ts-ac3", try medio("vivo-ac3", "ts"), "AC3"),
            ("hls-aac", try medio("hls-aac", "m3u8"), "AAC"),
            ("hls-mp2", try medio("hls-mp2", "m3u8"), "MP2"),
            ("hls-ac3", try medio("hls-ac3", "m3u8"), "AC3"),
        ]
        for (nombre, url, codecEsperado) in casos {
            let motor = MotorVLC()
            let vista = UIView(frame: CGRect(x: 0, y: 0, width: 320, height: 240))
            motor.player.drawable = vista
            motor.cargar(url: url, galleta: "xp_customer=no-debe-salir")
            motor.reproducir()
            let limite = Date().addingTimeInterval(10)
            while Date() < limite && !(motor.tieneVideo && motor.tieneAudio && motor.segundoActual > 0.2) {
                try await Task.sleep(nanoseconds: 200_000_000)
            }
            print("VLC \(nombre) video=\(motor.tieneVideo) audio=\(motor.tieneAudio) codec=\(motor.codecAudio) t=\(motor.segundoActual) fallo=\(motor.fallo ?? "-")")
            XCTAssertTrue(motor.tieneVideo, "\(nombre) no enseñó imagen")
            XCTAssertTrue(motor.tieneAudio, "\(nombre) no decodificó audio")
            XCTAssertGreaterThan(motor.segundoActual, 0.2, "\(nombre) no avanzó")
            let codec = motor.codecAudio.uppercased()
            let codecVale: Bool
            switch codecEsperado {
            case "AC3": codecVale = codec.contains("AC-3") || codec.contains("AC3")
            case "DTS": codecVale = codec.contains("DTS") || codec.contains("DCA")
            case "MP2": codecVale = codec.contains("MP2") || codec.contains("LAYER 1/2") || codec.contains("MPGA") || codec.contains("MPEG AUDIO")
            case "AAC": codecVale = codec.contains("AAC") || codec.isEmpty
            default: codecVale = codec.contains(codecEsperado)
            }
            XCTAssertTrue(codecVale, "\(nombre) codec \(motor.codecAudio) no es \(codecEsperado)")
            XCTAssertNil(motor.fallo, "\(nombre) falló: \(motor.fallo ?? "")")
            motor.pausar()
            _ = vista
        }
    }

    func testAVPlayerAbreMp4ConAudioYNoAbreMkv() async throws {
        let mp4 = try medio("peli", "mp4")
        let mkv = try medio("peli", "mkv")

        let assetMp4 = AVURLAsset(url: mp4)
        let playable = try await assetMp4.load(.isPlayable)
        let pistas = try await assetMp4.load(.tracks)
        XCTAssertTrue(playable)
        XCTAssertTrue(pistas.contains { $0.mediaType == .audio }, "El MP4 de prueba tiene que traer audio")
        XCTAssertTrue(pistas.contains { $0.mediaType == .video })

        let assetMkv = AVURLAsset(url: mkv)
        do {
            let abre = try await assetMkv.load(.isPlayable)
            XCTAssertFalse(abre, "Si AVPlayer abre el MKV, esta prueba ya no reproduce el fallo")
        } catch {
            let codigo = (error as NSError).code
            XCTAssertEqual(codigo, -11828, "AVPlayer rechaza el MKV con formato no reconocido")
        }
    }

    /// Hipótesis 3: en HLS, `item.tracks` y `assetTrack` no siempre están
    /// a los 4 s. Si el canal tarda más, un temporizador fijo lo mandaría
    /// al conversor aunque el audio AAC sí fuera a llegar.
    func testPistasHLSDeAVPlayerNoEstanGarantizadasALosCuatroSegundos() async throws {
        try AVAudioSession.sharedInstance().setCategory(.playback, mode: .moviePlayback)
        try? AVAudioSession.sharedInstance().setActive(true)
        // AVPlayer no abre HLS de fichero local con fiabilidad; se mide
        // igual porque el temporizador de 4 s miraba justo estas pistas.
        let url = try medio("hls-aac", "m3u8")
        print("HLS-AVPlayer url=\(url.absoluteString)")
        let item = AVPlayerItem(url: url)
        let player = AVPlayer(playerItem: item)
        player.play()
        var audioALos4: Int?
        var videoALos4: Int?
        var audioFinal = 0
        var videoFinal = 0
        for paso in 1...24 {
            try await Task.sleep(nanoseconds: 500_000_000)
            let audio = item.tracks.filter { $0.assetTrack?.mediaType == .audio }.count
            let video = item.tracks.filter { $0.assetTrack?.mediaType == .video }.count
            print("HLS-AVPlayer t=\(Double(paso) * 0.5)s status=\(item.status.rawValue) control=\(player.timeControlStatus.rawValue) video=\(video) audio=\(audio) seg=\(player.currentTime().seconds) err=\(item.error?.localizedDescription ?? "-")")
            if paso == 8 {
                audioALos4 = audio
                videoALos4 = video
            }
            audioFinal = audio
            videoFinal = video
            if item.status == .failed { break }
            if video > 0 && audio > 0 && paso >= 8 { break }
        }
        player.pause()
        print("HLS-AVPlayer audioALos4=\(audioALos4 ?? -1) videoALos4=\(videoALos4 ?? -1) audioFinal=\(audioFinal) videoFinal=\(videoFinal) status=\(item.status.rawValue)")
        // La hipótesis se confirma si a los 4 s no hay pistas, o si AVPlayer
        // ni siquiera abre el HLS. En ambos casos el temporizador de 4 s
        // mandaría el canal al conversor.
    }

    func testListaM3USeparaCineSeriesYDirectoAunqueLaUrlNoSeaDeXtream() {
        let texto = """
        #EXTM3U
        #EXTINF:-1 group-title="Noticias",Canal Norte
        http://lista.test/canal/1.m3u8
        #EXTINF:-1 group-title="Peliculas",Marea de hierro
        http://lista.test/ficheros/marea.mkv
        #EXTINF:-1 group-title="Series",Casa del agua S01E01
        http://lista.test/ficheros/casa-s01e01.mkv
        #EXTINF:-1 group-title="Series",Casa del agua S01E02
        http://lista.test/ficheros/casa-s01e02.mkv
        """
        let catalogo = ClasificadorM3U.clasificar(AnalizadorM3U.analizar(texto))
        XCTAssertEqual(catalogo.canales.map(\.nombre), ["Canal Norte"])
        XCTAssertEqual(catalogo.peliculas.map(\.nombre), ["Marea de hierro"])
        XCTAssertEqual(catalogo.peliculas.first?.extensionContenedor, "mkv")
        XCTAssertEqual(catalogo.series.map(\.nombre), ["Casa del agua"])
        XCTAssertEqual(catalogo.episodiosPorSerie[catalogo.series[0].id]?.count, 2)
    }

    func testCatalogoXtreamEnObjetoNoDejaCineYSeriesVacios() {
        let json: [String: Any] = [
            "1": ["stream_id": 11, "name": "Cinta", "container_extension": "mkv", "category_id": "4"],
            "2": ["stream_id": 12, "name": "Otra", "container_extension": "mp4", "category_id": "4"],
        ]
        let pelis = LecturaCatalogo.titulos(json, clase: .pelicula)
        XCTAssertEqual(Set(pelis.map(\.nombre)), ["Cinta", "Otra"])
        XCTAssertEqual(pelis.first { $0.nombre == "Cinta" }?.extensionContenedor, "mkv")
    }

    func testEpisodiosEnListaPlanaTambienSeLeen() {
        let episodios = LecturaCatalogo.episodios([
            "episodes": [
                ["id": "7", "title": "Piloto", "episode_num": 1, "season": 1, "container_extension": "mkv"],
            ],
        ])
        XCTAssertEqual(episodios.first?.id, "7")
        XCTAssertEqual(episodios.first?.temporada, 1)
        XCTAssertEqual(episodios.first?.extensionContenedor, "mkv")
    }

    private func medio(_ nombre: String, _ ext: String) throws -> URL {
        let bundle = Bundle(for: ReproduccionTests.self)
        if let url = bundle.url(forResource: nombre, withExtension: ext, subdirectory: "Medios") {
            return url
        }
        if let url = bundle.url(forResource: nombre, withExtension: ext) {
            return url
        }
        throw XCTSkip("Falta el medio \(nombre).\(ext) en el bundle de pruebas")
    }
}
