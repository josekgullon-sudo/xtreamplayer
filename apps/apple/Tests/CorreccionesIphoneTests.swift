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

    func testCatalogoXtreamRealArmaMejorValoradasYRecientes() {
        let json: [[String: Any]] = (1...10).map { i in
            [
                "stream_id": i,
                "name": "Cinta \(i)",
                "stream_icon": "https://panel.test/\(i).jpg",
                "category_id": i.isMultiple(of: 2) ? "10" : "11",
                "rating": String(format: "%.1f", locale: Locale(identifier: "en_US_POSIX"), 6.0 + Double(i) * 0.2),
                "added": "\(1_720_000_000 + i)",
                "year": "2025",
            ]
        }
        let peliculas = LecturaCatalogo.titulos(json, clase: .pelicula)
        XCTAssertEqual(peliculas.count, 10)
        XCTAssertTrue(peliculas.allSatisfy { !$0.cartel.isEmpty })
        let filas = PortadaCatalogo.armar(
            titulos: peliculas,
            categorias: [
                Categoria(id: "10", nombre: "Drama", cuantos: 5),
                Categoria(id: "11", nombre: "Suspense", cuantos: 5),
            ],
            hoy: 2026
        )
        XCTAssertEqual(filas.first?.titulo, "Mejor valoradas")
        XCTAssertEqual(filas.first?.numerada, true)
        XCTAssertGreaterThanOrEqual(filas.first?.items.count ?? 0, 4)
        XCTAssertTrue(filas.contains { $0.titulo == "Añadidas recientemente" })
        XCTAssertTrue(filas.contains { $0.titulo == "Drama" })
    }

    func testDatosDeNoParteLaDuracionDeLaSerie() {
        let serie = Titulo(
            id: "s1", nombre: "Cables", cartel: "x", categoriaId: "s",
            extensionContenedor: "", clase: .serie,
            anio: "2026", nota: "8.5", generos: "Suspense", duracion: "46 min/ep"
        )
        let texto = PortadaCatalogo.datosDe(serie)
        XCTAssertTrue(texto.contains("46\u{00A0}min/ep"))
        XCTAssertFalse(texto.contains("46 min/ep"))
    }

    func testCoverBigTambienCuentaComoCaratulaEnUnPanelReal() {
        let json: [[String: Any]] = (1...8).map { i in
            [
                "stream_id": i,
                "name": "Cinta \(i)",
                "cover_big": "https://panel.test/grande\(i).jpg",
                "category_id": "10",
                "rating": "8.0",
                "added": "\(1_720_000_000 + i)",
                "year": "2025",
            ]
        }
        let peliculas = LecturaCatalogo.titulos(json, clase: .pelicula)
        XCTAssertTrue(peliculas.allSatisfy { $0.cartel.contains("grande") })
        let filas = PortadaCatalogo.armar(
            titulos: peliculas,
            categorias: [Categoria(id: "10", nombre: "Drama", cuantos: 8)],
            hoy: 2026
        )
        XCTAssertEqual(filas.first?.titulo, "Mejor valoradas")
        XCTAssertTrue(filas.contains { $0.titulo == "Añadidas recientemente" })
    }

    func testEstrenosSinCaratulaNoEscondenLasMejorValoradas() {
        var titulos: [Titulo] = (1...8).map { i in
            Titulo(
                id: "n\(i)", nombre: "Nueva \(i)", cartel: "",
                categoriaId: "cine", extensionContenedor: "mp4", clase: .pelicula,
                anio: "2026", nota: "9.0", alta: Double(1_800_000_000 + i)
            )
        }
        titulos += (1...8).map { i in
            Titulo(
                id: "v\(i)", nombre: "Con arte \(i)", cartel: "https://panel.test/v\(i).jpg",
                categoriaId: "cine", extensionContenedor: "mp4", clase: .pelicula,
                anio: "2024", nota: "\(7 + i)", alta: Double(1_700_000_000 + i)
            )
        }
        let filas = PortadaCatalogo.armar(
            titulos: titulos,
            categorias: [Categoria(id: "cine", nombre: "Cine", cuantos: 16)],
            hoy: 2026
        )
        XCTAssertEqual(filas.first?.titulo, "Mejor valoradas")
        XCTAssertTrue(filas.first?.items.allSatisfy { !$0.cartel.isEmpty } ?? false)
        XCTAssertTrue(filas.contains { $0.titulo == "Añadidas recientemente" })
    }

    func testVistaPreviaTraeImagenesYBastantesTitulosParaLasFilas() {
        let catalogo = VistaPrevia.catalogo
        XCTAssertGreaterThanOrEqual(catalogo.peliculas.count, 10)
        XCTAssertGreaterThanOrEqual(catalogo.series.count, 10)
        XCTAssertGreaterThanOrEqual(catalogo.categoriasCine.count, 3)
        XCTAssertGreaterThanOrEqual(catalogo.categoriasSeries.count, 2)
        XCTAssertGreaterThanOrEqual(catalogo.categoriasDirecto.count, 4)
        XCTAssertTrue(catalogo.canales.allSatisfy { !$0.logo.isEmpty })
        XCTAssertTrue(catalogo.peliculas.allSatisfy { !$0.cartel.isEmpty && !$0.fondo.isEmpty })
        XCTAssertTrue(catalogo.series.allSatisfy { !$0.cartel.isEmpty && !$0.fondo.isEmpty })
        let cine = PortadaCatalogo.armar(titulos: catalogo.peliculas, categorias: catalogo.categoriasCine, hoy: 2026)
        let series = PortadaCatalogo.armar(titulos: catalogo.series, categorias: catalogo.categoriasSeries, hoy: 2026)
        XCTAssertEqual(cine.first?.titulo, "Mejor valoradas")
        XCTAssertEqual(cine.first?.numerada, true)
        XCTAssertTrue(cine.contains { $0.titulo == "Añadidas recientemente" })
        XCTAssertEqual(series.first?.titulo, "Mejor valoradas")
        XCTAssertTrue(series.contains { $0.titulo == "Añadidas recientemente" })
        let casa = catalogo.series.first { $0.nombre == "Casa del agua" }
        XCTAssertNotNil(casa)
        let episodios = catalogo.episodiosPorSerie[casa!.id] ?? []
        XCTAssertTrue(episodios.contains { $0.temporada == 1 })
        XCTAssertTrue(episodios.contains { $0.temporada == 2 })
        XCTAssertEqual(episodios.map(\.temporada).min(), 1)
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

    func testFichaAprovechaRepartoDuracionYDirectorDelPanel() {
        let base = Titulo(id: "9", nombre: "Cinta", cartel: "", categoriaId: "1", extensionContenedor: "mp4", clase: .pelicula)
        let ficha = LecturaCatalogo.ficha([
            "info": [
                "plot": "Un faro.",
                "cast": "Elena Varela, Hugo Martín",
                "duration": "01:52:00",
                "director": "Clara Soto",
                "releasedate": "2024-03-01",
            ],
        ], sobre: base)
        XCTAssertEqual(ficha.reparto, "Elena Varela, Hugo Martín")
        XCTAssertEqual(ficha.duracion, "112 min")
        XCTAssertEqual(ficha.director, "Clara Soto")
        XCTAssertEqual(ficha.anio, "2024")
    }

    func testSeriesUsanLastModifiedComoAlta() {
        let series = LecturaCatalogo.titulos([
            ["series_id": 4, "name": "Relato", "cover": "https://ejemplo.test/s.jpg", "last_modified": "1710000000", "releaseDate": "2023-05-01"],
        ], clase: .serie)
        XCTAssertEqual(series.first?.alta, 1_710_000_000)
        XCTAssertEqual(series.first?.anio, "2023")
    }

    func testEpisodioTraeFotogramaYSinopsis() {
        let episodios = LecturaCatalogo.episodios([
            "episodes": [
                "1": [[
                    "id": "e1",
                    "title": "El muelle",
                    "episode_num": 1,
                    "container_extension": "mp4",
                    "info": ["movie_image": "https://ejemplo.test/e1.jpg", "plot": "Llega la marea.", "duration": "00:48:00"],
                ]],
            ],
        ])
        XCTAssertEqual(episodios.first?.cartel, "https://ejemplo.test/e1.jpg")
        XCTAssertEqual(episodios.first?.sinopsis, "Llega la marea.")
        XCTAssertEqual(episodios.first?.duracion, "48 min")
    }

    func testLlaveTmdbCoincideConLaWeb() {
        let peli = Titulo(id: "1", nombre: "30 (2007) HD", cartel: "x", categoriaId: "c", extensionContenedor: "mp4", clase: .pelicula, anio: "2007")
        XCTAssertEqual(PortadaCatalogo.llaveDeTitulo("30 (2007) HD"), "302007")
        XCTAssertEqual(PortadaCatalogo.llaveTmdb(peli), "p:302007:2007")
        let serie = Titulo(id: "2", nombre: "Alien", cartel: "x", categoriaId: "s", extensionContenedor: "", clase: .serie, anio: "1979")
        XCTAssertEqual(PortadaCatalogo.llaveTmdb(serie), "s:alien:1979")
    }

    func testConMetaPoneFondoSinopsisYGenerosYRespetaElNombre() {
        let base = Titulo(
            id: "1", nombre: "Marea de hierro 4K", cartel: "https://panel.test/c.jpg",
            categoriaId: "c", extensionContenedor: "mp4", clase: .pelicula,
            sinopsis: "", anio: "", nota: "10", generos: ""
        )
        let meta = MetaTitulo(
            llave: PortadaCatalogo.llaveTmdb(base),
            fondo: "https://image.tmdb.org/t/p/w1280/fondo.jpg",
            cartel: "https://image.tmdb.org/t/p/w342/cartel.jpg",
            sinopsis: "Una tormenta y un faro.",
            nota: 8.16,
            votos: 1200,
            generos: "Drama, Suspense",
            anio: "2024"
        )
        let mejor = PortadaCatalogo.conMeta(base, meta)
        XCTAssertEqual(mejor.nombre, "Marea de hierro 4K")
        XCTAssertEqual(mejor.cartel, "https://panel.test/c.jpg")
        XCTAssertEqual(mejor.fondo, meta.fondo)
        XCTAssertEqual(mejor.sinopsis, "Una tormenta y un faro.")
        XCTAssertEqual(mejor.generos, "Drama, Suspense")
        XCTAssertEqual(mejor.nota, "8.2")
        XCTAssertEqual(mejor.votos, 1200)
        XCTAssertEqual(mejor.anio, "2024")
    }

    func testSinMetaLaFichaSeQuedaConElPanel() {
        let base = Titulo(
            id: "1", nombre: "Cinta", cartel: "https://panel.test/c.jpg",
            categoriaId: "c", extensionContenedor: "mp4", clase: .pelicula,
            sinopsis: "Lo que mandó el panel", anio: "2020", nota: "7.1", generos: "Drama"
        )
        let igual = PortadaCatalogo.conMeta(base, nil)
        XCTAssertEqual(igual.sinopsis, "Lo que mandó el panel")
        XCTAssertEqual(igual.fondo, "")
        XCTAssertEqual(igual.cartel, "https://panel.test/c.jpg")
    }

    func testMetaYRepartoSeLeenComoLosMandaLaCasa() {
        let metas = MetadatosTmdb.metas(desde: [
            "activo": true,
            "meta": [[
                "llave": "p:cinta:2024",
                "fondo": "https://image.tmdb.org/t/p/w1280/f.jpg",
                "cartel": "https://image.tmdb.org/t/p/w342/c.jpg",
                "sinopsis": "Sinopsis",
                "nota": 7.8,
                "votos": 90,
                "generos": "Drama",
                "anio": "2024",
            ]],
        ])
        XCTAssertEqual(metas.first?.fondo, "https://image.tmdb.org/t/p/w1280/f.jpg")
        XCTAssertEqual(metas.first?.nota, 7.8)
        let gente = MetadatosTmdb.actores(desde: [
            "reparto": [
                ["nombre": "Elena Varela", "personaje": "Irene", "foto": "https://image.tmdb.org/t/p/w185/a.jpg"],
                ["nombre": "", "personaje": "Nadie", "foto": ""],
            ],
        ])
        XCTAssertEqual(gente.count, 1)
        XCTAssertEqual(gente.first?.personaje, "Irene")
    }
}
