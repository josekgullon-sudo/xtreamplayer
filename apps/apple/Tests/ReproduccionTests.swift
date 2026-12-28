import AVFoundation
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
        let conversor = FormatosReproduccion.urlConversor(vale: "abc")
        XCTAssertEqual(conversor?.host, "totalplayer.app")
        XCTAssertEqual(conversor?.path, "/api/remux")
        XCTAssertTrue(conversor?.query?.contains("v=abc") == true)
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
