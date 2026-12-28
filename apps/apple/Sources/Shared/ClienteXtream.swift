import Foundation

/// Catálogo de una lista Xtream que el usuario ha escrito en este aparato.
///
/// No pasa por totalplayer.app: esa línea es suya y el servidor de la
/// plataforma rechazaría un panel que no sea público. Las credenciales
/// salen del Llavero solo en el momento de pedir.
enum ClienteXtream {
    static func pedir(servidor: String, usuario: String, clave: String, accion: String, extra: [String: String] = [:]) async throws -> Any {
        var base = servidor.trimmingCharacters(in: .whitespacesAndNewlines)
        if !base.contains("://") { base = "http://\(base)" }
        while base.hasSuffix("/") { base.removeLast() }
        var componentes = URLComponents(string: "\(base)/player_api.php")
        var items = [
            URLQueryItem(name: "username", value: usuario),
            URLQueryItem(name: "password", value: clave),
            URLQueryItem(name: "action", value: accion),
        ]
        for (claveExtra, valor) in extra {
            items.append(URLQueryItem(name: claveExtra, value: valor))
        }
        componentes?.queryItems = items
        guard let url = componentes?.url else { throw FalloApp.mensaje("Servidor inválido") }
        var peticion = URLRequest(url: url)
        // Un get_vod_streams de un panel grande pasa de los 90 s. Si se
        // corta, Cine queda vacío y el directo, que es más corto, sí llega.
        peticion.timeoutInterval = 180
        // Muchos paneles IPTV solo contestan si el cliente se presenta como VLC
        peticion.setValue("VLC/3.0.20 LibVLC/3.0.20", forHTTPHeaderField: "User-Agent")
        let (datos, respuesta) = try await URLSession.shared.data(for: peticion)
        let codigo = (respuesta as? HTTPURLResponse)?.statusCode ?? 0
        guard (200..<300).contains(codigo) else {
            throw FalloApp.mensaje("Tu lista respondió \(codigo)")
        }
        return try JSONSerialization.jsonObject(with: datos)
    }

    static func urlDirecto(servidor: String, usuario: String, clave: String, id: String) -> URL? {
        url(servidor, "live", usuario, clave, "\(id).m3u8")
    }

    static func urlPelicula(servidor: String, usuario: String, clave: String, id: String, ext: String) -> URL? {
        let contenedor = ext.isEmpty ? "mp4" : ext
        return url(servidor, "movie", usuario, clave, "\(id).\(contenedor)")
    }

    static func urlEpisodio(servidor: String, usuario: String, clave: String, id: String, ext: String) -> URL? {
        let contenedor = ext.isEmpty ? "mp4" : ext
        return url(servidor, "series", usuario, clave, "\(id).\(contenedor)")
    }

    private static func url(_ servidor: String, _ clase: String, _ usuario: String, _ clave: String, _ fichero: String) -> URL? {
        var base = servidor.trimmingCharacters(in: .whitespacesAndNewlines)
        if !base.contains("://") { base = "http://\(base)" }
        while base.hasSuffix("/") { base.removeLast() }
        let u = usuario.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? usuario
        let c = clave.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? clave
        return URL(string: "\(base)/\(clase)/\(u)/\(c)/\(fichero)")
    }
}

enum LecturaCatalogo {
    static func categorias(_ json: Any) -> [Categoria] {
        filas(json).compactMap { fila in
            let id = texto(fila["category_id"])
            let nombre = texto(fila["category_name"])
            guard !id.isEmpty else { return nil }
            return Categoria(id: id, nombre: nombre.isEmpty ? id : nombre)
        }
    }

    /// El panel manda las carpetas sin decir cuántos títulos hay dentro.
    /// El contador se saca del catálogo ya leído: si no, todas las pastillas
    /// enseñan «0» aunque la carpeta esté llena, que es lo que se vio en
    /// la compilación 13 con una lista Xtream real.
    static func conCuentas(_ categorias: [Categoria], ids: [String]) -> [Categoria] {
        var cuentas: [String: Int] = [:]
        for id in ids where !id.isEmpty {
            cuentas[id, default: 0] += 1
        }
        return categorias.map { cat in
            var copia = cat
            copia.cuantos = cuentas[cat.id] ?? 0
            return copia
        }
    }

    /// Ficha de `get_vod_info` o `get_series_info`. El listado no trae
    /// sinopsis ni géneros; esto sí, cuando el panel los manda.
    static func ficha(_ json: Any, sobre titulo: Titulo) -> Titulo {
        guard let objeto = json as? [String: Any] else { return titulo }
        let info = objeto["info"] as? [String: Any] ?? objeto
        var copia = titulo
        let trama = texto(info["plot"]).isEmpty ? texto(info["description"]) : texto(info["plot"])
        if !trama.isEmpty { copia.sinopsis = trama }
        let genero = texto(info["genre"])
        if !genero.isEmpty { copia.generos = genero }
        let nota = texto(info["rating"])
        if !nota.isEmpty { copia.nota = nota }
        let anio = anioDe(info)
        if !anio.isEmpty { copia.anio = anio }
        let cartel = primero(texto(info["movie_image"]), texto(info["cover_big"]), texto(info["cover"]))
        if copia.cartel.isEmpty, !cartel.isEmpty { copia.cartel = cartel }
        let elenco = primero(texto(info["cast"]), texto(info["actors"]))
        if !elenco.isEmpty { copia.reparto = elenco }
        let duracion = duracionDe(texto(info["duration"]), segundos: texto(info["duration_secs"]))
        if !duracion.isEmpty { copia.duracion = duracion }
        let porEpisodio = duracionDe(texto(info["episode_run_time"]), segundos: "")
        if copia.duracion.isEmpty, !porEpisodio.isEmpty {
            copia.duracion = porEpisodio.replacingOccurrences(of: " min", with: " min/ep")
        }
        let director = texto(info["director"])
        if !director.isEmpty { copia.director = director }
        return copia
    }

    /// «112 min», de lo que mande el panel. El reloj «01:52:00» se pasa a
    /// minutos, igual que en Android y en la web.
    static func duracionDe(_ bruto: String, segundos: String) -> String {
        let t = bruto.trimmingCharacters(in: .whitespacesAndNewlines)
        if t.range(of: #"^\d+:\d{2}:\d{2}$"#, options: .regularExpression) != nil {
            let partes = t.split(separator: ":").compactMap { Int($0) }
            if partes.count == 3 {
                let min = partes[0] * 60 + partes[1]
                return min > 0 ? "\(min) min" : ""
            }
        }
        if let n = Int(t), n > 0 { return "\(n) min" }
        if let s = Int(segundos.trimmingCharacters(in: .whitespacesAndNewlines)), s >= 60 {
            return "\(Int((Double(s) / 60.0).rounded())) min"
        }
        return ""
    }

    static func canales(_ json: Any) -> [Canal] {
        filas(json).compactMap { fila in
            let id = texto(fila["stream_id"])
            guard !id.isEmpty else { return nil }
            return Canal(
                id: id,
                nombre: texto(fila["name"]),
                logo: texto(fila["stream_icon"]),
                categoriaId: texto(fila["category_id"]),
                epgId: texto(fila["epg_channel_id"]),
                urlPropia: ""
            )
        }
    }

    static func titulos(_ json: Any, clase: ClaseMedio) -> [Titulo] {
        filas(json).compactMap { fila in
            let id = clase == .serie ? texto(fila["series_id"]) : texto(fila["stream_id"])
            guard !id.isEmpty else { return nil }
            let alta = Double(texto(fila["added"])) ?? Double(texto(fila["last_modified"])) ?? 0
            return Titulo(
                id: id,
                nombre: texto(fila["name"]),
                cartel: primero(
                    texto(fila["stream_icon"]),
                    texto(fila["cover"]),
                    texto(fila["cover_big"]),
                    texto(fila["movie_image"])
                ),
                categoriaId: texto(fila["category_id"]),
                extensionContenedor: texto(fila["container_extension"]),
                clase: clase,
                sinopsis: texto(fila["plot"]),
                anio: anioDe(fila),
                nota: texto(fila["rating"]),
                alta: alta,
                generos: texto(fila["genre"]),
                reparto: primero(texto(fila["cast"]), texto(fila["actors"]))
            )
        }
    }

    static func episodios(_ json: Any) -> [Episodio] {
        guard let objeto = json as? [String: Any] else { return [] }
        var salida: [Episodio] = []
        // Unos paneles mandan `episodes` por temporada; otros, una lista
        // plana. Si solo se lee el diccionario, la serie abre sin capítulos.
        if let plano = objeto["episodes"] as? [[String: Any]] {
            for fila in plano { if let ep = episodio(fila, temporada: texto(fila["season"])) { salida.append(ep) } }
        } else {
            let temporadas = objeto["episodes"] as? [String: Any] ?? [:]
            for (temporada, valor) in temporadas {
                let lista = filas(valor)
                for fila in lista {
                    if let ep = episodio(fila, temporada: temporada) { salida.append(ep) }
                }
            }
        }
        return salida.sorted { ($0.temporada, $0.numero) < ($1.temporada, $1.numero) }
    }

    private static func episodio(_ fila: [String: Any], temporada: String) -> Episodio? {
        let id = texto(fila["id"])
        guard !id.isEmpty else { return nil }
        let info = fila["info"] as? [String: Any] ?? [:]
        return Episodio(
            id: id,
            nombre: texto(fila["title"]),
            temporada: Int(temporada) ?? Int(texto(fila["season"])) ?? 0,
            numero: Int(texto(fila["episode_num"])) ?? 0,
            extensionContenedor: texto(fila["container_extension"]),
            cartel: texto(info["movie_image"]),
            sinopsis: texto(info["plot"]),
            duracion: duracionDe(texto(info["duration"]), segundos: texto(info["duration_secs"]))
        )
    }

    static func guia(_ json: Any) -> [ProgramaGuia] {
        let objeto = json as? [String: Any]
        let filas = objeto?["epg_listings"] as? [[String: Any]] ?? []
        return filas.enumerated().map { indice, fila in
            ProgramaGuia(
                id: "\(indice)-\(texto(fila["start"]))",
                titulo: decodificarTitulo(texto(fila["title"])),
                inicio: texto(fila["start"]),
                fin: texto(fila["end"])
            )
        }
    }

    /// Unos paneles mandan un array; otros, un objeto con las filas dentro
    /// o indexadas por número. Leer solo el array deja Cine y Series vacíos
    /// aunque el directo, que casi siempre es array, sí aparezca.
    static func filas(_ json: Any) -> [[String: Any]] {
        if let lista = json as? [[String: Any]] { return lista }
        if let lista = json as? [Any] {
            return lista.compactMap { $0 as? [String: Any] }
        }
        guard let objeto = json as? [String: Any] else { return [] }
        for clave in ["streams", "movies", "series", "vod", "available_channels", "js"] {
            let dentro = filas(objeto[clave] as Any)
            if !dentro.isEmpty { return dentro }
        }
        let valores = objeto.values.compactMap { $0 as? [String: Any] }
        if valores.count == objeto.count, !valores.isEmpty { return valores }
        return []
    }

    private static func texto(_ valor: Any?) -> String {
        if let s = valor as? String { return s == "null" ? "" : s }
        if let n = valor as? NSNumber { return n.stringValue }
        if let i = valor as? Int { return String(i) }
        return ""
    }

    private static func primero(_ valores: String...) -> String {
        valores.first { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty } ?? ""
    }

    private static func anioDe(_ fila: [String: Any]) -> String {
        let candidatos = [texto(fila["year"]), texto(fila["releasedate"]), texto(fila["releaseDate"]), texto(fila["release_date"])]
        for candidato in candidatos {
            if let rango = candidato.range(of: #"(19|20)\d{2}"#, options: .regularExpression) {
                return String(candidato[rango])
            }
        }
        return ""
    }

    /// Xtream manda a menudo el título de la guía en Base64.
    private static func decodificarTitulo(_ crudo: String) -> String {
        guard let datos = Data(base64Encoded: crudo),
              let texto = String(data: datos, encoding: .utf8),
              !texto.isEmpty
        else { return crudo }
        return texto
    }
}
