import Foundation

/// Catálogo sintético solo para revisar pantallas.
///
/// No viaja como contenido de la app: solo se enciende con el argumento
/// `-VistaPrevia`. Los nombres son inventados, del mismo estilo que la
/// demostración de la web. En producción la aplicación arranca vacía.
enum VistaPrevia {
    static var activa: Bool {
        ProcessInfo.processInfo.arguments.contains("-VistaPrevia")
    }

    static var pantalla: String {
        let args = ProcessInfo.processInfo.arguments
        if let indice = args.firstIndex(of: "-Pantalla"), args.indices.contains(indice + 1) {
            return args[indice + 1]
        }
        return "inicio"
    }

    @MainActor
    static func sembrar(en sesion: SesionApp) {
        sesion.marca = "Sala Demo"
        if pantalla == "login" || pantalla == "lista" {
            sesion.origen = nil
            return
        }
        sesion.origen = .m3uPropio
        sesion.aplicar(catalogo)
        sesion.peliculas = sesion.peliculas.enumerated().map { indice, titulo in
            var copia = titulo
            copia.anio = "2024"
            copia.nota = String(format: "%.1f", locale: Locale(identifier: "en_US_POSIX"), 8.4 - Double(indice) * 0.2)
            copia.alta = Double(1_720_000_000 + indice)
            copia.generos = indice.isMultiple(of: 2) ? "Drama" : "Suspense"
            copia.sinopsis = "Una historia inventada para revisar la ficha: el mar, un faro y una decisión que no se puede deshacer."
            copia.reparto = "Elena Varela, Hugo Martín, Inés Prado"
            return copia
        }
        sesion.series = sesion.series.enumerated().map { indice, titulo in
            var copia = titulo
            copia.anio = "2025"
            copia.nota = String(format: "%.1f", locale: Locale(identifier: "en_US_POSIX"), 8.1 - Double(indice) * 0.15)
            copia.alta = Double(1_721_000_000 + indice)
            copia.generos = "Drama"
            copia.sinopsis = "Una serie inventada para revisar temporadas, episodios y el banner de la portada."
            copia.reparto = "Marina Soler, Pablo Quintero"
            return copia
        }
        sesion.favoritos = ["live:norte", "pelicula:marea"]
        sesion.vistos = [
            Visto(
                llave: "vod:marea", titulo: "Marea de hierro", cartel: "",
                clase: "vod", idStream: "marea", extensionContenedor: "mp4",
                serieId: "", temporada: 0, episodio: 0, segundo: 820, duracion: 5400
            ),
        ]
        if pantalla == "reproductor", let canal = sesion.canales.first {
            sesion.reproduciendo = PedidoReproduccion(
                titulo: canal.nombre,
                url: URL(string: "https://example.invalid/vista-previa")!,
                galleta: nil,
                visto: Visto(
                    llave: "live:\(canal.id)", titulo: canal.nombre, cartel: canal.logo,
                    clase: "live", idStream: canal.id, extensionContenedor: "m3u8",
                    serieId: "", temporada: 0, episodio: 0, segundo: 0, duracion: 0
                ),
                esDirecto: true
            )
        }
    }

    static var catalogo: ClasificadorM3U.Catalogo {
        ClasificadorM3U.clasificar(AnalizadorM3U.analizar(lista))
    }

    static func reparto(de titulo: Titulo) -> [ActorReparto] {
        titulo.reparto.split(separator: ",").map {
            ActorReparto(nombre: $0.trimmingCharacters(in: .whitespaces), personaje: "", foto: "")
        }
    }

    /// Lista inventada con las tres secciones. Las URL imitan las de un
    /// panel Xtream para ejercitar el mismo clasificador que una lista real.
    static let lista = """
    #EXTM3U
    #EXTINF:-1 tvg-logo="" group-title="General",Canal Norte
    https://demo.totalplayer.test/live/demo/demo/1.m3u8
    #EXTINF:-1 group-title="General",Sala Horizonte
    https://demo.totalplayer.test/live/demo/demo/2.m3u8
    #EXTINF:-1 group-title="General",Cine 24
    https://demo.totalplayer.test/live/demo/demo/3.m3u8
    #EXTINF:-1 group-title="General",Noticias Alba
    https://demo.totalplayer.test/live/demo/demo/4.m3u8
    #EXTINF:-1 group-title="Deportes",Arena Uno
    https://demo.totalplayer.test/live/demo/demo/5.m3u8
    #EXTINF:-1 group-title="Deportes",Faro Deportes
    https://demo.totalplayer.test/live/demo/demo/6.m3u8
    #EXTINF:-1 group-title="Documentales",Documenta
    https://demo.totalplayer.test/live/demo/demo/7.m3u8
    #EXTINF:-1 group-title="Infantil",Luna Infantil
    https://demo.totalplayer.test/live/demo/demo/8.m3u8
    #EXTINF:-1 group-title="Cine",Marea de hierro
    https://demo.totalplayer.test/movie/demo/demo/101.mp4
    #EXTINF:-1 group-title="Cine",La habitación 17
    https://demo.totalplayer.test/movie/demo/demo/102.mp4
    #EXTINF:-1 group-title="Cine",Noche cerrada
    https://demo.totalplayer.test/movie/demo/demo/103.mp4
    #EXTINF:-1 group-title="Cine",El faro del sur
    https://demo.totalplayer.test/movie/demo/demo/104.mp4
    #EXTINF:-1 group-title="Cine",Cartas desde Liria
    https://demo.totalplayer.test/movie/demo/demo/105.mp4
    #EXTINF:-1 group-title="Cine",Último andén
    https://demo.totalplayer.test/movie/demo/demo/106.mp4
    #EXTINF:-1 group-title="Series",Puerto Escondido S01E01
    https://demo.totalplayer.test/series/demo/demo/201.mp4
    #EXTINF:-1 group-title="Series",Puerto Escondido S01E02
    https://demo.totalplayer.test/series/demo/demo/202.mp4
    #EXTINF:-1 group-title="Series",Puerto Escondido S01E03
    https://demo.totalplayer.test/series/demo/demo/203.mp4
    #EXTINF:-1 group-title="Series",Las horas quietas S01E01
    https://demo.totalplayer.test/series/demo/demo/204.mp4
    #EXTINF:-1 group-title="Series",Las horas quietas S01E02
    https://demo.totalplayer.test/series/demo/demo/205.mp4
    #EXTINF:-1 group-title="Series",Casa del agua S02E01
    https://demo.totalplayer.test/series/demo/demo/206.mp4
    """
}
