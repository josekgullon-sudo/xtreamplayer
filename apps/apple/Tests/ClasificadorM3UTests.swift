import XCTest
@testable import TotalPlayer

final class ClasificadorM3UTests: XCTestCase {
    func testSeparaDirectoCineYSeriesComoLaNativaDeAndroid() {
        let texto = """
        #EXTM3U
        #EXTINF:-1 group-title="General",Canal Norte
        http://lista.test/live/ana/clave/1.ts
        #EXTINF:-1 group-title="Cine",Marea de hierro
        http://lista.test/movie/ana/clave/101.mp4
        #EXTINF:-1 group-title="Series",Puerto Escondido S01E01
        http://lista.test/series/ana/clave/201.mp4
        #EXTINF:-1 group-title="Series",Puerto Escondido S01E02
        http://lista.test/series/ana/clave/202.mp4
        """
        let catalogo = ClasificadorM3U.clasificar(AnalizadorM3U.analizar(texto))
        XCTAssertEqual(catalogo.canales.map(\.nombre), ["Canal Norte"])
        XCTAssertEqual(catalogo.peliculas.map(\.nombre), ["Marea de hierro"])
        XCTAssertEqual(catalogo.series.map(\.nombre), ["Puerto Escondido"])
        XCTAssertEqual(catalogo.episodiosPorSerie[catalogo.series[0].id]?.count, 2)
        XCTAssertEqual(catalogo.peliculas.first?.urlPropia, "http://lista.test/movie/ana/clave/101.mp4")
    }

    func testGrupoCineSinRutaXtreamTambienEntraEnPeliculas() {
        let texto = """
        #EXTM3U
        #EXTINF:-1 group-title="Películas estrenos",Noche cerrada
        http://cdn.test/vod/noche.mp4
        """
        let catalogo = ClasificadorM3U.clasificar(AnalizadorM3U.analizar(texto))
        XCTAssertTrue(catalogo.canales.isEmpty)
        XCTAssertEqual(catalogo.peliculas.first?.nombre, "Noche cerrada")
    }

    func testListaGrandeNoPierdeEntradas() {
        var texto = "#EXTM3U\n"
        for i in 1...3000 {
            texto += "#EXTINF:-1 group-title=\"Directo\",Canal \(i)\nhttp://lista.test/live/u/p/\(i).ts\n"
        }
        for i in 1...800 {
            texto += "#EXTINF:-1 group-title=\"Cine\",Peli \(i)\nhttp://lista.test/movie/u/p/\(i).mp4\n"
        }
        for i in 1...200 {
            texto += "#EXTINF:-1 group-title=\"Series\",Serie \(i) S01E01\nhttp://lista.test/series/u/p/\(i).mp4\n"
        }
        let catalogo = ClasificadorM3U.clasificar(AnalizadorM3U.analizar(texto))
        XCTAssertEqual(catalogo.canales.count, 3000)
        XCTAssertEqual(catalogo.peliculas.count, 800)
        XCTAssertEqual(catalogo.series.count, 200)
        XCTAssertEqual(catalogo.canales.last?.nombre, "Canal 3000")
    }

    func testVistaPreviaClasificaLasTresSecciones() {
        let catalogo = VistaPrevia.catalogo
        XCTAssertFalse(catalogo.canales.isEmpty)
        XCTAssertFalse(catalogo.peliculas.isEmpty)
        XCTAssertFalse(catalogo.series.isEmpty)
        XCTAssertGreaterThanOrEqual(catalogo.episodiosPorSerie.values.map(\.count).reduce(0, +), 20)
        XCTAssertGreaterThanOrEqual(catalogo.peliculas.count, 10)
        XCTAssertGreaterThanOrEqual(catalogo.series.count, 10)
    }
}
