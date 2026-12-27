import Foundation

/// Catálogo sintético solo para revisar pantallas.
///
/// No viaja como contenido de la app: solo se enciende con el argumento
/// `-VistaPrevia`. Los nombres son inventados, del mismo estilo que la
/// demostración de la web. En producción la aplicación arranca vacía.
/// Las carátulas, fondos, logos y caras viven en el bundle y solo se
/// enlazan aquí: sin imagen, `PortadaCatalogo` esconde «Mejor valoradas»
/// y «Añadidas recientemente», y la revisión no enseña esas filas.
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
        sesion.peliculas = sesion.peliculas.map { adornar($0, fichas: fichasCine) }
        sesion.series = sesion.series.map { adornar($0, fichas: fichasSeries) }
        sesion.canales = sesion.canales.map { canal in
            var copia = canal
            if copia.logo.isEmpty { copia.logo = recurso(logosCanal[canal.nombre] ?? "") }
            return copia
        }
        sesion.episodiosM3U = sesion.episodiosM3U.mapValues { episodios in
            episodios.map { episodio in
                var copia = episodio
                if copia.sinopsis.isEmpty {
                    copia.sinopsis = "Un episodio inventado para revisar la ficha de la serie."
                }
                if copia.duracion.isEmpty { copia.duracion = "48 min" }
                return copia
            }
        }
        sesion.favoritos = ["live:norte", "pelicula:marea"]
        let cartelMarea = sesion.peliculas.first { $0.nombre == "Marea de hierro" }?.cartel ?? ""
        let cartelCasa = sesion.series.first { $0.nombre == "Casa del agua" }?.cartel ?? ""
        sesion.vistos = [
            Visto(
                llave: "vod:marea", titulo: "Marea de hierro", cartel: cartelMarea,
                clase: "vod", idStream: "marea", extensionContenedor: "mp4",
                serieId: "", temporada: 0, episodio: 0, segundo: 820, duracion: 5400
            ),
            Visto(
                llave: "serie:casa", titulo: "Casa del agua", cartel: cartelCasa,
                clase: "serie", idStream: "casa", extensionContenedor: "mp4",
                serieId: "casa", temporada: 1, episodio: 2, segundo: 640, duracion: 2880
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
        var catalogo = ClasificadorM3U.clasificar(AnalizadorM3U.analizar(lista))
        catalogo.canales = catalogo.canales.map { canal in
            var copia = canal
            if copia.logo.isEmpty { copia.logo = recurso(logosCanal[canal.nombre] ?? "") }
            return copia
        }
        catalogo.peliculas = catalogo.peliculas.map { adornar($0, fichas: fichasCine) }
        catalogo.series = catalogo.series.map { adornar($0, fichas: fichasSeries) }
        return catalogo
    }

    static func reparto(de titulo: Titulo) -> [ActorReparto] {
        titulo.reparto.split(separator: ",").map { trozo in
            let nombre = trozo.trimmingCharacters(in: .whitespaces)
            return ActorReparto(nombre: nombre, personaje: "", foto: recurso(caras[nombre] ?? ""))
        }
    }

    /// Recurso del bundle. Vacío si el PNG no está: la tarjeta sigue
    /// enseñando el nombre debajo, no un hueco roto.
    static func recurso(_ nombre: String) -> String {
        guard !nombre.isEmpty else { return "" }
        let candidatos = [
            Bundle.main.url(forResource: nombre, withExtension: "png", subdirectory: "VistaPrevia"),
            Bundle.main.url(forResource: nombre, withExtension: "png"),
        ]
        return candidatos.compactMap { $0?.absoluteString }.first ?? ""
    }

    private static func adornar(_ titulo: Titulo, fichas: [String: FichaEjemplo]) -> Titulo {
        guard let ficha = fichas[titulo.nombre] else { return titulo }
        var copia = titulo
        copia.cartel = recurso(ficha.cartel)
        copia.fondo = recurso(ficha.fondo)
        copia.anio = ficha.anio
        copia.nota = ficha.nota
        copia.alta = ficha.alta
        copia.generos = ficha.generos
        copia.sinopsis = ficha.sinopsis
        copia.reparto = ficha.reparto
        copia.duracion = ficha.duracion
        copia.director = ficha.director
        return copia
    }

    private struct FichaEjemplo {
        var cartel: String
        var fondo: String
        var anio: String
        var nota: String
        var alta: Double
        var generos: String
        var sinopsis: String
        var reparto: String
        var duracion: String
        var director: String
    }

    private static let logosCanal: [String: String] = [
        "Canal Norte": "logo-norte",
        "Sala Horizonte": "logo-horizonte",
        "Cine 24": "logo-cine24",
        "Noticias Alba": "logo-alba",
        "Arena Uno": "logo-arenauno",
        "Faro Deportes": "logo-farodep",
        "Documenta": "logo-documenta",
        "Luna Infantil": "logo-luna",
        "Radio Puerto": "logo-radio",
        "Meteo Sur": "logo-meteo",
        "Cocina 8": "logo-cocina",
        "Historia Viva": "logo-historia",
    ]

    private static let caras: [String: String] = [
        "Elena Varela": "cara-elena",
        "Hugo Martín": "cara-hugo",
        "Inés Prado": "cara-ines",
        "Marina Soler": "cara-marina",
        "Pablo Quintero": "cara-pablo",
        "Lucía Ferrer": "cara-lucia",
        "Diego Salas": "cara-diego",
        "Nora Vidal": "cara-nora",
    ]

    private static let fichasCine: [String: FichaEjemplo] = [
        "Marea de hierro": ficha("marea", "2024", "8.4", 1_720_000_012, "Drama", "Una historia inventada para revisar la ficha: el mar, un faro y una decisión que no se puede deshacer.", "Elena Varela, Hugo Martín, Inés Prado", "112 min", "Clara Soto"),
        "La habitación 17": ficha("habitacion", "2025", "8.2", 1_720_000_011, "Suspense", "Una llave, un pasillo y alguien que no debía estar al otro lado de la puerta.", "Hugo Martín, Lucía Ferrer", "104 min", "Clara Soto"),
        "Noche cerrada": ficha("noche", "2026", "8.0", 1_720_000_010, "Suspense", "La ciudad apaga las luces y deja a tres desconocidos en la misma azotea.", "Inés Prado, Diego Salas", "98 min", "Mateo Rivas"),
        "El faro del sur": ficha("faro", "2023", "7.8", 1_720_000_009, "Drama", "Un farero cuenta los barcos que no vuelven y escribe cartas que nadie recoge.", "Elena Varela, Nora Vidal", "121 min", "Mateo Rivas"),
        "Cartas desde Liria": ficha("cartas", "2025", "7.6", 1_720_000_008, "Drama", "Dos hermanas heredan un archivo de cartas y descubren un viaje que nunca se hizo.", "Lucía Ferrer, Inés Prado", "109 min", "Clara Soto"),
        "Último andén": ficha("anden", "2024", "7.5", 1_720_000_007, "Suspense", "El último tren de la noche se detiene donde no hay estación.", "Diego Salas, Hugo Martín", "101 min", "Mateo Rivas"),
        "Vidrio y sal": ficha("vidrio", "2026", "8.6", 1_720_000_020, "Drama", "Una sopladora de vidrio vuelve al pueblo cuando el mar se lleva el taller.", "Nora Vidal, Elena Varela", "118 min", "Clara Soto"),
        "La casa de enfrente": ficha("enfrente", "2025", "7.9", 1_720_000_018, "Suspense", "Alguien enciende la misma lámpara cada noche en la casa de enfrente.", "Pablo Quintero, Lucía Ferrer", "96 min", "Mateo Rivas"),
        "Kilómetro 12": ficha("km12", "2024", "7.3", 1_720_000_006, "Drama", "Un mecánico y una conductora coinciden en una gasolinera que ya no sale en el mapa.", "Diego Salas, Marina Soler", "107 min", "Clara Soto"),
        "Arena blanca": ficha("arena", "2023", "7.1", 1_720_000_005, "Drama", "Después del verano, la playa guarda una caja que nadie quiere abrir.", "Inés Prado, Nora Vidal", "99 min", "Mateo Rivas"),
        "El silencio del muelle": ficha("muelle", "2026", "8.1", 1_720_000_019, "Suspense", "Los pescadores dejan de hablar del barco que atracó sin luces.", "Hugo Martín, Pablo Quintero", "114 min", "Clara Soto"),
        "Tres inviernos": ficha("inviernos", "2022", "7.4", 1_720_000_004, "Drama", "Una familia vuelve a la casa de la sierra tres inviernos después.", "Elena Varela, Diego Salas", "126 min", "Mateo Rivas"),
    ]

    private static let fichasSeries: [String: FichaEjemplo] = [
        "Casa del agua": ficha("casa", "2025", "8.1", 1_721_000_010, "Drama", "Una serie inventada para revisar temporadas, episodios y el banner de la portada.", "Marina Soler, Pablo Quintero", "48 min/ep", "Clara Soto"),
        "Las horas quietas": ficha("horas", "2024", "7.9", 1_721_000_009, "Drama", "En un pueblo donde el reloj se para, cada hora dura lo que alguien se atreve a contar.", "Lucía Ferrer, Diego Salas", "45 min/ep", "Mateo Rivas"),
        "Puerto Escondido": ficha("puerto", "2026", "7.8", 1_721_000_008, "Suspense", "Un puerto que no aparece en las cartas náuticas recibe un barco cada luna nueva.", "Nora Vidal, Hugo Martín", "50 min/ep", "Clara Soto"),
        "Línea de costa": ficha("costa", "2025", "8.3", 1_721_000_012, "Drama", "Tres generaciones discuten quién se queda la casa frente al mar.", "Elena Varela, Marina Soler", "47 min/ep", "Mateo Rivas"),
        "Barrio Norte": ficha("barrio", "2024", "7.6", 1_721_000_007, "Drama", "Un mercado de barrio guarda secretos que nadie apunta en el libro de cuentas.", "Pablo Quintero, Inés Prado", "42 min/ep", "Clara Soto"),
        "Hotel Miramar": ficha("hotel", "2026", "8.0", 1_721_000_011, "Suspense", "El hotel cierra en invierno, pero alguien sigue pidiendo la habitación del fondo.", "Diego Salas, Lucía Ferrer", "52 min/ep", "Mateo Rivas"),
        "Los mapas rotos": ficha("mapas", "2023", "7.4", 1_721_000_006, "Drama", "Una cartógrafa reconstruye un mapa que alguien cortó a propósito.", "Nora Vidal, Elena Varela", "44 min/ep", "Clara Soto"),
        "Turno de noche": ficha("turno", "2025", "7.7", 1_721_000_005, "Suspense", "En el hospital, el turno de noche cambia de sitio los expedientes.", "Hugo Martín, Marina Soler", "49 min/ep", "Mateo Rivas"),
        "La pensión Alma": ficha("pension", "2024", "7.2", 1_721_000_004, "Drama", "Una pensión de cuatro habitaciones y huéspedes que no dan su apellido.", "Inés Prado, Pablo Quintero", "41 min/ep", "Clara Soto"),
        "Cables": ficha("cables", "2026", "8.5", 1_721_000_013, "Suspense", "Una avería deja a un edificio entero escuchando las llamadas de los demás.", "Diego Salas, Nora Vidal", "46 min/ep", "Mateo Rivas"),
    ]

    private static func ficha(
        _ clave: String, _ anio: String, _ nota: String, _ alta: Double,
        _ generos: String, _ sinopsis: String, _ reparto: String, _ duracion: String, _ director: String
    ) -> FichaEjemplo {
        FichaEjemplo(
            cartel: "cartel-\(clave)", fondo: "fondo-\(clave)", anio: anio, nota: nota, alta: alta,
            generos: generos, sinopsis: sinopsis, reparto: reparto, duracion: duracion, director: director
        )
    }

    /// Lista inventada con varias carpetas. Las URL imitan las de un
    /// panel Xtream para ejercitar el mismo clasificador que una lista real.
    static let lista = """
    #EXTM3U
    #EXTINF:-1 group-title="General",Canal Norte
    https://demo.totalplayer.test/live/demo/demo/1.m3u8
    #EXTINF:-1 group-title="General",Sala Horizonte
    https://demo.totalplayer.test/live/demo/demo/2.m3u8
    #EXTINF:-1 group-title="General",Cine 24
    https://demo.totalplayer.test/live/demo/demo/3.m3u8
    #EXTINF:-1 group-title="Noticias",Noticias Alba
    https://demo.totalplayer.test/live/demo/demo/4.m3u8
    #EXTINF:-1 group-title="Deportes",Arena Uno
    https://demo.totalplayer.test/live/demo/demo/5.m3u8
    #EXTINF:-1 group-title="Deportes",Faro Deportes
    https://demo.totalplayer.test/live/demo/demo/6.m3u8
    #EXTINF:-1 group-title="Documentales",Documenta
    https://demo.totalplayer.test/live/demo/demo/7.m3u8
    #EXTINF:-1 group-title="Infantil",Luna Infantil
    https://demo.totalplayer.test/live/demo/demo/8.m3u8
    #EXTINF:-1 group-title="General",Radio Puerto
    https://demo.totalplayer.test/live/demo/demo/9.m3u8
    #EXTINF:-1 group-title="Noticias",Meteo Sur
    https://demo.totalplayer.test/live/demo/demo/10.m3u8
    #EXTINF:-1 group-title="Documentales",Cocina 8
    https://demo.totalplayer.test/live/demo/demo/11.m3u8
    #EXTINF:-1 group-title="Documentales",Historia Viva
    https://demo.totalplayer.test/live/demo/demo/12.m3u8
    #EXTINF:-1 group-title="Estrenos",Marea de hierro
    https://demo.totalplayer.test/movie/demo/demo/101.mp4
    #EXTINF:-1 group-title="Suspense",La habitación 17
    https://demo.totalplayer.test/movie/demo/demo/102.mp4
    #EXTINF:-1 group-title="Suspense",Noche cerrada
    https://demo.totalplayer.test/movie/demo/demo/103.mp4
    #EXTINF:-1 group-title="Drama",El faro del sur
    https://demo.totalplayer.test/movie/demo/demo/104.mp4
    #EXTINF:-1 group-title="Drama",Cartas desde Liria
    https://demo.totalplayer.test/movie/demo/demo/105.mp4
    #EXTINF:-1 group-title="Suspense",Último andén
    https://demo.totalplayer.test/movie/demo/demo/106.mp4
    #EXTINF:-1 group-title="Estrenos",Vidrio y sal
    https://demo.totalplayer.test/movie/demo/demo/107.mp4
    #EXTINF:-1 group-title="Suspense",La casa de enfrente
    https://demo.totalplayer.test/movie/demo/demo/108.mp4
    #EXTINF:-1 group-title="Drama",Kilómetro 12
    https://demo.totalplayer.test/movie/demo/demo/109.mp4
    #EXTINF:-1 group-title="Drama",Arena blanca
    https://demo.totalplayer.test/movie/demo/demo/110.mp4
    #EXTINF:-1 group-title="Estrenos",El silencio del muelle
    https://demo.totalplayer.test/movie/demo/demo/111.mp4
    #EXTINF:-1 group-title="Drama",Tres inviernos
    https://demo.totalplayer.test/movie/demo/demo/112.mp4
    #EXTINF:-1 group-title="Drama",Casa del agua S01E01
    https://demo.totalplayer.test/series/demo/demo/201.mp4
    #EXTINF:-1 group-title="Drama",Casa del agua S01E02
    https://demo.totalplayer.test/series/demo/demo/202.mp4
    #EXTINF:-1 group-title="Drama",Casa del agua S02E01
    https://demo.totalplayer.test/series/demo/demo/203.mp4
    #EXTINF:-1 group-title="Drama",Casa del agua S02E02
    https://demo.totalplayer.test/series/demo/demo/204.mp4
    #EXTINF:-1 group-title="Drama",Las horas quietas S01E01
    https://demo.totalplayer.test/series/demo/demo/205.mp4
    #EXTINF:-1 group-title="Drama",Las horas quietas S01E02
    https://demo.totalplayer.test/series/demo/demo/206.mp4
    #EXTINF:-1 group-title="Suspense",Puerto Escondido S01E01
    https://demo.totalplayer.test/series/demo/demo/207.mp4
    #EXTINF:-1 group-title="Suspense",Puerto Escondido S01E02
    https://demo.totalplayer.test/series/demo/demo/208.mp4
    #EXTINF:-1 group-title="Suspense",Puerto Escondido S01E03
    https://demo.totalplayer.test/series/demo/demo/209.mp4
    #EXTINF:-1 group-title="Drama",Línea de costa S01E01
    https://demo.totalplayer.test/series/demo/demo/210.mp4
    #EXTINF:-1 group-title="Drama",Línea de costa S01E02
    https://demo.totalplayer.test/series/demo/demo/211.mp4
    #EXTINF:-1 group-title="Drama",Barrio Norte S01E01
    https://demo.totalplayer.test/series/demo/demo/212.mp4
    #EXTINF:-1 group-title="Drama",Barrio Norte S01E02
    https://demo.totalplayer.test/series/demo/demo/213.mp4
    #EXTINF:-1 group-title="Suspense",Hotel Miramar S01E01
    https://demo.totalplayer.test/series/demo/demo/214.mp4
    #EXTINF:-1 group-title="Suspense",Hotel Miramar S01E02
    https://demo.totalplayer.test/series/demo/demo/215.mp4
    #EXTINF:-1 group-title="Drama",Los mapas rotos S01E01
    https://demo.totalplayer.test/series/demo/demo/216.mp4
    #EXTINF:-1 group-title="Drama",Los mapas rotos S01E02
    https://demo.totalplayer.test/series/demo/demo/217.mp4
    #EXTINF:-1 group-title="Suspense",Turno de noche S01E01
    https://demo.totalplayer.test/series/demo/demo/218.mp4
    #EXTINF:-1 group-title="Suspense",Turno de noche S01E02
    https://demo.totalplayer.test/series/demo/demo/219.mp4
    #EXTINF:-1 group-title="Drama",La pensión Alma S01E01
    https://demo.totalplayer.test/series/demo/demo/220.mp4
    #EXTINF:-1 group-title="Drama",La pensión Alma S01E02
    https://demo.totalplayer.test/series/demo/demo/221.mp4
    #EXTINF:-1 group-title="Suspense",Cables S01E01
    https://demo.totalplayer.test/series/demo/demo/222.mp4
    #EXTINF:-1 group-title="Suspense",Cables S01E02
    https://demo.totalplayer.test/series/demo/demo/223.mp4
    """
}
