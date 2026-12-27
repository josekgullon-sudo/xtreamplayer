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
        peticion.timeoutInterval = 90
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
        let anio = texto(info["year"]).isEmpty ? String(texto(info["releasedate"]).prefix(4)) : texto(info["year"])
        if !anio.isEmpty { copia.anio = anio }
        let cartel = texto(info["movie_image"]).isEmpty ? texto(info["cover"]) : texto(info["movie_image"])
        if copia.cartel.isEmpty, !cartel.isEmpty { copia.cartel = cartel }
        return copia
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
            return Titulo(
                id: id,
                nombre: texto(fila["name"]),
                cartel: texto(fila["stream_icon"]).isEmpty ? texto(fila["cover"]) : texto(fila["stream_icon"]),
                categoriaId: texto(fila["category_id"]),
                extensionContenedor: texto(fila["container_extension"]),
                clase: clase,
                sinopsis: texto(fila["plot"]),
                anio: texto(fila["year"]).isEmpty ? String(texto(fila["releasedate"]).prefix(4)) : texto(fila["year"]),
                nota: texto(fila["rating"]),
                alta: Double(texto(fila["added"])) ?? 0,
                generos: texto(fila["genre"])
            )
        }
    }

    static func episodios(_ json: Any) -> [Episodio] {
        guard let objeto = json as? [String: Any] else { return [] }
        let temporadas = objeto["episodes"] as? [String: Any] ?? [:]
        var salida: [Episodio] = []
        for (temporada, valor) in temporadas {
            let lista = valor as? [[String: Any]] ?? []
            for fila in lista {
                let id = texto(fila["id"])
                guard !id.isEmpty else { continue }
                salida.append(
                    Episodio(
                        id: id,
                        nombre: texto(fila["title"]),
                        temporada: Int(temporada) ?? 0,
                        numero: Int(texto(fila["episode_num"])) ?? 0,
                        extensionContenedor: texto(fila["container_extension"])
                    )
                )
            }
        }
        return salida.sorted { ($0.temporada, $0.numero) < ($1.temporada, $1.numero) }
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

    private static func filas(_ json: Any) -> [[String: Any]] {
        json as? [[String: Any]] ?? []
    }

    private static func texto(_ valor: Any?) -> String {
        if let s = valor as? String { return s }
        if let n = valor as? NSNumber { return n.stringValue }
        if let i = valor as? Int { return String(i) }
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
