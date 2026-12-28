import Foundation

/// Trocea una lista M3U en directo, películas y series.
///
/// Un M3U no dice de qué es cada cosa. El que genera un panel Xtream sí lo
/// deja en la dirección: `/live/`, `/movie/` y `/series/`. Android ya
/// clasifica así; la primera app de iPhone metía las treinta mil entradas
/// en «canales» y dejaba Cine y Series vacíos. Lo que no encaje se queda
/// en directo, que es donde menos molesta, salvo que el grupo lo desmienta.
enum ClasificadorM3U {
    struct Catalogo {
        var canales: [Canal]
        var peliculas: [Titulo]
        var series: [Titulo]
        var episodiosPorSerie: [String: [Episodio]]
        var categoriasDirecto: [Categoria]
        var categoriasCine: [Categoria]
        var categoriasSeries: [Categoria]
    }

    static func clasificar(_ entradas: [EntradaM3U]) -> Catalogo {
        var canales: [Canal] = []
        var peliculas: [Titulo] = []
        var episodiosPorSerie: [String: [Episodio]] = [:]
        var cartelesSerie: [String: String] = [:]
        var gruposSerie: [String: String] = [:]

        for (indice, entrada) in entradas.enumerated() {
            switch seccion(url: entrada.url, grupo: entrada.grupo, nombre: entrada.nombre) {
            case .pelicula:
                peliculas.append(
                    Titulo(
                        id: "m3u-p-\(indice)",
                        nombre: entrada.nombre,
                        cartel: entrada.logo,
                        categoriaId: entrada.grupo,
                        extensionContenedor: extensionDe(entrada.url, porDefecto: "mp4"),
                        clase: .pelicula,
                        urlPropia: entrada.url
                    )
                )
            case .serie, .episodio:
                let ficha = fichaSerie(entrada.nombre)
                let serieId = "m3u-s-\(ficha.serie)"
                let episodio = Episodio(
                    id: "m3u-e-\(indice)",
                    nombre: ficha.episodioNombre,
                    temporada: ficha.temporada,
                    numero: ficha.numero == 0 ? (episodiosPorSerie[serieId]?.count ?? 0) + 1 : ficha.numero,
                    extensionContenedor: extensionDe(entrada.url, porDefecto: "mp4"),
                    urlPropia: entrada.url,
                    cartel: entrada.logo
                )
                episodiosPorSerie[serieId, default: []].append(episodio)
                if cartelesSerie[serieId] == nil { cartelesSerie[serieId] = entrada.logo }
                if gruposSerie[serieId] == nil { gruposSerie[serieId] = entrada.grupo }
            case .directo:
                canales.append(
                    Canal(
                        id: "m3u-\(indice)-\(entrada.nombre)",
                        nombre: entrada.nombre,
                        logo: entrada.logo,
                        categoriaId: entrada.grupo,
                        epgId: entrada.epg,
                        urlPropia: entrada.url
                    )
                )
            }
        }

        let series: [Titulo] = episodiosPorSerie.keys.sorted().map { serieId in
            let nombre = String(serieId.dropFirst("m3u-s-".count))
            let episodios = (episodiosPorSerie[serieId] ?? []).sorted {
                ($0.temporada, $0.numero) < ($1.temporada, $1.numero)
            }
            episodiosPorSerie[serieId] = episodios
            return Titulo(
                id: serieId,
                nombre: nombre,
                cartel: cartelesSerie[serieId] ?? "",
                categoriaId: gruposSerie[serieId] ?? "Series",
                extensionContenedor: "",
                clase: .serie
            )
        }

        return Catalogo(
            canales: canales,
            peliculas: peliculas,
            series: series,
            episodiosPorSerie: episodiosPorSerie,
            categoriasDirecto: AnalizadorM3U.categorias(de: canales),
            categoriasCine: AnalizadorM3U.categorias(de: peliculas),
            categoriasSeries: AnalizadorM3U.categorias(de: series)
        )
    }

    static func seccion(url: String, grupo: String, nombre: String) -> ClaseMedio {
        let camino = url.lowercased()
        if camino.contains("/series/") { return .serie }
        if camino.contains("/movie/") || camino.contains("/movies/") { return .pelicula }
        if camino.contains("/live/") { return .directo }

        let g = llano(grupo)
        if contienePalabra(g, ["serie", "series", "novela", "novelas", "temporada"]) { return .serie }
        if contienePalabra(g, ["cine", "pelicula", "peliculas", "movie", "movies", "vod", "estrenos", "film", "films"]) {
            return .pelicula
        }

        // Un episodio suelto en un grupo genérico: «Nombre S01E02».
        // El respaldo de fichaSerie devolvía temporada 1 aunque el nombre
        // no trajera episodio, y un canal sin /live/ acababa en Series.
        // En una lista de internet eso deja Cine vacío y Series llenas
        // de canales que no se pueden abrir.
        let ficha = fichaSerie(nombre)
        if ficha.temporada > 0 && ficha.numero > 0 { return .serie }
        return .directo
    }

    static func fichaSerie(_ nombre: String) -> (serie: String, temporada: Int, numero: Int, episodioNombre: String) {
        let patron = #"^(.*?)[\s._\-]*[Ss](\d{1,2})[\s._\-]*[Ee](\d{1,3})"#
        if let regex = try? NSRegularExpression(pattern: patron),
           let match = regex.firstMatch(in: nombre, range: NSRange(nombre.startIndex..., in: nombre)),
           match.numberOfRanges >= 4,
           let r1 = Range(match.range(at: 1), in: nombre),
           let r2 = Range(match.range(at: 2), in: nombre),
           let r3 = Range(match.range(at: 3), in: nombre)
        {
            let serie = String(nombre[r1]).trimmingCharacters(in: CharacterSet(charactersIn: " -._"))
            let temporada = Int(nombre[r2]) ?? 1
            let numero = Int(nombre[r3]) ?? 0
            let limpia = serie.isEmpty ? nombre : serie
            return (limpia, temporada, numero, nombre)
        }
        let cruz = #"^(.*?)[\s._\-]*(\d{1,2})[xX](\d{1,3})"#
        if let regex = try? NSRegularExpression(pattern: cruz),
           let match = regex.firstMatch(in: nombre, range: NSRange(nombre.startIndex..., in: nombre)),
           match.numberOfRanges >= 4,
           let r1 = Range(match.range(at: 1), in: nombre),
           let r2 = Range(match.range(at: 2), in: nombre),
           let r3 = Range(match.range(at: 3), in: nombre)
        {
            let serie = String(nombre[r1]).trimmingCharacters(in: CharacterSet(charactersIn: " -._"))
            return (serie.isEmpty ? nombre : serie, Int(nombre[r2]) ?? 1, Int(nombre[r3]) ?? 0, nombre)
        }
        return (nombre, 0, 0, nombre)
    }

    private static func extensionDe(_ url: String, porDefecto: String) -> String {
        let limpia = url.split(separator: "?").first.map(String.init) ?? url
        let ext = (limpia as NSString).pathExtension.lowercased()
        return ext.isEmpty ? porDefecto : ext
    }

    private static func llano(_ texto: String) -> String {
        texto.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: Locale(identifier: "es"))
            .lowercased()
    }

    private static func contienePalabra(_ texto: String, _ palabras: [String]) -> Bool {
        let rodeado = " \(texto.replacingOccurrences(of: #"[^a-z0-9]+"#, with: " ", options: .regularExpression)) "
        return palabras.contains { rodeado.contains(" \($0) ") }
    }
}
