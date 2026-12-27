import XCTest
@testable import TotalPlayer

final class CatalogoTests: XCTestCase {
    func testLeeCanalesXtreamConIdentificadorNumerico() {
        let json: [[String: Any]] = [
            ["stream_id": 42, "name": "Canal Norte", "stream_icon": "https://ejemplo.test/n.png", "category_id": "7", "epg_channel_id": "norte"],
        ]
        let canales = LecturaCatalogo.canales(json)
        XCTAssertEqual(canales.count, 1)
        XCTAssertEqual(canales[0].id, "42")
        XCTAssertEqual(canales[0].nombre, "Canal Norte")
        XCTAssertEqual(canales[0].categoriaId, "7")
    }

    func testLeeSeriesYEpisodios() {
        let series = LecturaCatalogo.titulos(
            [["series_id": "9", "name": "Serie de prueba", "cover": "https://ejemplo.test/s.jpg", "category_id": "3"]],
            clase: .serie
        )
        XCTAssertEqual(series.first?.id, "9")
        XCTAssertEqual(series.first?.clase, .serie)

        let episodios = LecturaCatalogo.episodios([
            "episodes": [
                "1": [
                    ["id": "100", "title": "Piloto", "episode_num": "1", "container_extension": "mp4"],
                ],
            ],
        ])
        XCTAssertEqual(episodios.first?.id, "100")
        XCTAssertEqual(episodios.first?.temporada, 1)
    }

    func testGuiaEnBase64() {
        let titulo = Data("Telediario".utf8).base64EncodedString()
        let guia = LecturaCatalogo.guia([
            "epg_listings": [
                ["title": titulo, "start": "2026-12-26 21:00:00", "end": "2026-12-26 21:30:00"],
            ],
        ])
        XCTAssertEqual(guia.first?.titulo, "Telediario")
    }

    func testRutasDeLaCasa() {
        XCTAssertEqual(ClienteCasa.casa.absoluteString, "https://totalplayer.app")
        let directo = ClienteXtream.urlDirecto(servidor: "lista.ejemplo.test:8080", usuario: "ana", clave: "secreto", id: "15")
        XCTAssertEqual(directo?.absoluteString, "http://lista.ejemplo.test:8080/live/ana/secreto/15.m3u8")
    }

    func testGetPhpSeReconoceComoXtream() {
        let creds = EnlaceLista.credencialesXtream(desde: "http://lista.ejemplo.test:8080/get.php?username=ana&password=secreto&type=m3u_plus")
        XCTAssertEqual(creds?.servidor, "http://lista.ejemplo.test:8080")
        XCTAssertEqual(creds?.usuario, "ana")
        XCTAssertEqual(creds?.clave, "secreto")
        XCTAssertTrue(EnlaceLista.pareceGetPhp("http://lista.ejemplo.test/get.php?username=a&password=b"))
    }
}
