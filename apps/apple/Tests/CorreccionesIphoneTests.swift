import XCTest
@testable import TotalPlayer

final class CorreccionesIphoneTests: XCTestCase {
    func testContadoresXtreamSalenDelCatalogoNoDeLaCarpeta() {
        let carpetas = LecturaCatalogo.categorias([
            ["category_id": "10", "category_name": "Películas"],
            ["category_id": 11, "category_name": "Películas 4K"],
            ["category_id": "12", "category_name": "Vacía"],
        ])
        XCTAssertEqual(carpetas.map(\.cuantos), [0, 0, 0], "El panel no manda el recuento")

        let peliculas = LecturaCatalogo.titulos([
            ["stream_id": 1, "name": "Una", "category_id": "10", "rating": "7.9", "added": "1700000000"],
            ["stream_id": 2, "name": "Otra", "category_id": 10, "rating": "6.5"],
            ["stream_id": 3, "name": "Cuatro", "category_id": "11"],
        ], clase: .pelicula)
        let contadas = LecturaCatalogo.conCuentas(carpetas, ids: peliculas.map(\.categoriaId))
        XCTAssertEqual(contadas.first { $0.id == "10" }?.cuantos, 2)
        XCTAssertEqual(contadas.first { $0.id == "11" }?.cuantos, 1)
        XCTAssertEqual(contadas.first { $0.id == "12" }?.cuantos, 0)
    }

    func testContadoresM3UCuentanCanalesPeliculasYSeries() {
        let texto = """
        #EXTM3U
        #EXTINF:-1 group-title="AFICIONES",Canal Uno
        http://lista.test/live/u/p/1.ts
        #EXTINF:-1 group-title="AFICIONES",Canal Dos
        http://lista.test/live/u/p/2.ts
        #EXTINF:-1 group-title="Películas",Cinta
        http://lista.test/movie/u/p/9.mp4
        #EXTINF:-1 group-title="Series",Relato S01E01
        http://lista.test/series/u/p/3.mp4
        #EXTINF:-1 group-title="Series",Relato S01E02
        http://lista.test/series/u/p/4.mp4
        """
        let catalogo = ClasificadorM3U.clasificar(AnalizadorM3U.analizar(texto))
        XCTAssertEqual(catalogo.categoriasDirecto.first?.cuantos, 2)
        XCTAssertEqual(catalogo.categoriasCine.first?.cuantos, 1)
        XCTAssertEqual(catalogo.categoriasSeries.first?.cuantos, 1)
    }

    func testPortadaNoInventaTendenciaYNumeraLasMejorValoradas() {
        let titulos = (1...8).map { i in
            Titulo(
                id: "\(i)", nombre: "Título \(i)", cartel: "https://ejemplo.test/\(i).jpg",
                categoriaId: "cine", extensionContenedor: "mp4", clase: .pelicula,
                anio: "2025", nota: "\(i)", alta: Double(1_700_000_000 + i)
            )
        }
        let filas = PortadaCatalogo.armar(
            titulos: titulos,
            categorias: [Categoria(id: "cine", nombre: "Películas", cuantos: 8)],
            hoy: 2026
        )
        XCTAssertEqual(filas.first?.titulo, "Mejor valoradas")
        XCTAssertEqual(filas.first?.numerada, true)
        XCTAssertEqual(filas.first?.items.first?.nombre, "Título 8")
        XCTAssertTrue(filas.contains { $0.titulo == "Añadidas recientemente" })
        XCTAssertTrue(filas.contains { $0.titulo == "Películas" })
        XCTAssertFalse(filas.contains { $0.titulo.localizedCaseInsensitiveContains("tendencia") })
        XCTAssertFalse(filas.contains { $0.titulo.localizedCaseInsensitiveContains("más vistas") })
    }

    func testBusquedaEncuentraCanalPeliculaYSerie() {
        let canales = [Canal(id: "1", nombre: "La 1 HD", logo: "", categoriaId: "g", epgId: "", urlPropia: "")]
        let pelis = [Titulo(id: "2", nombre: "La joven y el mar", cartel: "", categoriaId: "c", extensionContenedor: "mp4", clase: .pelicula)]
        let series = [Titulo(id: "3", nombre: "Mar abierto", cartel: "", categoriaId: "s", extensionContenedor: "", clase: .serie)]
        let aguja = "mar"
        XCTAssertTrue(pelis.contains { $0.nombre.localizedCaseInsensitiveContains(aguja) })
        XCTAssertTrue(series.contains { $0.nombre.localizedCaseInsensitiveContains(aguja) })
        XCTAssertFalse(canales.contains { $0.nombre.localizedCaseInsensitiveContains(aguja) })
        XCTAssertTrue(canales.contains { $0.nombre.localizedCaseInsensitiveContains("la 1") })
    }

    func testFichaAprovechaLaSinopsisDelPanel() {
        let base = Titulo(id: "9", nombre: "Cinta", cartel: "", categoriaId: "1", extensionContenedor: "mp4", clase: .pelicula)
        let ficha = LecturaCatalogo.ficha([
            "info": ["plot": "Un faro y una tormenta.", "genre": "Drama", "rating": "8.1", "year": "2024"],
        ], sobre: base)
        XCTAssertEqual(ficha.sinopsis, "Un faro y una tormenta.")
        XCTAssertEqual(ficha.generos, "Drama")
        XCTAssertEqual(ficha.nota, "8.1")
        XCTAssertEqual(ficha.anio, "2024")
    }
}
