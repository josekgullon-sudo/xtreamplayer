import Foundation

/// Habla con https://totalplayer.app con el mismo protocolo que la web y la
/// nativa de Android. No inventa rutas: si el servidor cambia el contrato,
/// esta clase tiene que cambiar con él.
actor ClienteCasa {
    static let compartido = ClienteCasa()
    static let casa = URL(string: "https://totalplayer.app")!

    private let sesion: URLSession

    init() {
        let config = URLSessionConfiguration.default
        config.httpCookieStorage = HTTPCookieStorage.shared
        config.httpShouldSetCookies = true
        config.httpCookieAcceptPolicy = .always
        config.timeoutIntervalForRequest = 90
        config.timeoutIntervalForResource = 180
        sesion = URLSession(configuration: config)
    }

    func entrar(usuario: String, clave: String, aparato: String, plataforma: String) async throws {
        let cuerpo: [String: String] = [
            "username": usuario,
            "password": clave,
            "deviceKey": aparato,
            "platform": plataforma,
        ]
        let (datos, respuesta) = try await pedir("/api/customer/login", metodo: "POST", json: cuerpo)
        try exigirOK(respuesta, datos: datos)
        if let galleta = galletaActual() {
            Llavero.guardar(galleta, cuenta: "galleta")
        }
    }

    func yo() async throws -> (tipo: String, marca: String) {
        restaurarGalleta()
        let (datos, respuesta) = try await pedir("/api/customer/me", metodo: "GET")
        try exigirOK(respuesta, datos: datos)
        let json = try objeto(datos)
        guard let lista = json["playlist"] as? [String: Any] else {
            throw FalloApp.mensaje("Tu proveedor no te ha asignado ninguna lista")
        }
        let tipo = lista["type"] as? String ?? "xtream"
        let marca = json["brand"] as? String ?? ""
        return (tipo, marca)
    }

    func salir() async {
        _ = try? await pedir("/api/customer/me", metodo: "DELETE")
        Llavero.borrar("galleta")
        HTTPCookieStorage.shared.cookies?.forEach { HTTPCookieStorage.shared.deleteCookie($0) }
    }

    func pedirCodigo(aparato: String) async throws -> String {
        let (datos, respuesta) = try await pedir("/api/tv/code", metodo: "POST", json: ["deviceKey": aparato])
        try exigirOK(respuesta, datos: datos)
        let json = try objeto(datos)
        guard let codigo = json["code"] as? String, !codigo.isEmpty else {
            throw FalloApp.mensaje("No se ha podido pedir un código")
        }
        return codigo
    }

    /// `esperando`, `caducado`, `sin-hueco` o `listo`.
    func estadoCodigo(_ codigo: String) async throws -> String {
        let ruta = "/api/tv/code?code=\(codigo.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? codigo)"
        let (datos, respuesta) = try await pedir(ruta, metodo: "GET")
        try exigirOK(respuesta, datos: datos)
        let json = try objeto(datos)
        let estado = json["estado"] as? String ?? "esperando"
        if estado == "listo", let galleta = galletaActual() {
            Llavero.guardar(galleta, cuenta: "galleta")
        }
        return estado
    }

    func catalogoXtream(accion: String, extra: [String: String] = [:]) async throws -> Any {
        restaurarGalleta()
        var partes = ["action=\(accion)"]
        for (clave, valor) in extra {
            let v = valor.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? valor
            partes.append("\(clave)=\(v)")
        }
        let (datos, respuesta) = try await pedir("/api/xtream?\(partes.joined(separator: "&"))", metodo: "GET")
        try exigirOK(respuesta, datos: datos)
        return try JSONSerialization.jsonObject(with: datos)
    }

    func listaM3U() async throws -> String {
        restaurarGalleta()
        let (datos, respuesta) = try await pedir("/api/m3u", metodo: "GET")
        try exigirOK(respuesta, datos: datos)
        return String(data: datos, encoding: .utf8) ?? ""
    }

    func enlaceParaVer(clase: String, id: String, ext: String) async throws -> EnlaceVideo {
        restaurarGalleta()
        var cuerpo: [String: String] = ["clase": clase, "id": id]
        if !ext.isEmpty { cuerpo["ext"] = ext }
        let (datos, respuesta) = try await pedir("/api/tele/ver", metodo: "POST", json: cuerpo)
        try exigirOK(respuesta, datos: datos)
        let json = try objeto(datos)
        guard let crudo = json["url"] as? String, !crudo.isEmpty else {
            throw FalloApp.mensaje("No hemos podido abrir esto. Prueba con otro.")
        }
        let url: URL
        if crudo.hasPrefix("/") {
            url = URL(string: crudo, relativeTo: Self.casa)!.absoluteURL
        } else if let absoluta = URL(string: crudo) {
            url = absoluta
        } else {
            throw FalloApp.mensaje("El enlace de vídeo no es válido")
        }
        let vale = json["vale"] as? String
        return EnlaceVideo(url: url, vale: vale?.isEmpty == false ? vale : nil)
    }

    /// Vale para una dirección de una lista propia. El conversor del
    /// servidor solo acepta vales, no la URL en claro.
    func vale(para url: URL) async -> String? {
        do {
            let (datos, respuesta) = try await pedir("/api/tele/vale", metodo: "POST", json: ["url": url.absoluteString])
            let codigo = (respuesta as? HTTPURLResponse)?.statusCode ?? 0
            guard (200..<300).contains(codigo),
                  let json = try? objeto(datos),
                  let vale = json["vale"] as? String,
                  !vale.isEmpty
            else { return nil }
            return vale
        } catch {
            return nil
        }
    }

    func leerVistos() async throws -> [Visto] {
        restaurarGalleta()
        let (datos, respuesta) = try await pedir("/api/vistos", metodo: "GET")
        if (respuesta as? HTTPURLResponse)?.statusCode == 401 { return [] }
        try exigirOK(respuesta, datos: datos)
        let json = try objeto(datos)
        let filas = json["vistos"] as? [[String: Any]] ?? []
        return filas.compactMap(Self.visto(desde:))
    }

    func apuntarVisto(_ visto: Visto) async {
        restaurarGalleta()
        let cuerpo: [String: Any] = [
            "llave": visto.llave,
            "titulo": visto.titulo,
            "cartel": visto.cartel,
            "clase": visto.clase,
            "idStream": visto.idStream,
            "extension": visto.extensionContenedor,
            "serieId": visto.serieId,
            "temporada": visto.temporada,
            "episodio": visto.episodio,
            "segundo": visto.segundo,
            "duracion": visto.duracion,
        ]
        _ = try? await pedir("/api/vistos", metodo: "POST", json: cuerpo)
    }

    func galletaParaVideo() -> String? {
        restaurarGalleta()
        return galletaActual()
    }

    /// Fondo, sinopsis, géneros y nota de TMDB para los títulos que se ven.
    /// Si el servidor no tiene clave, o TMDB no conoce el título, vuelve
    /// vacío y la pantalla se queda con lo del panel.
    func meta(de titulos: [Titulo]) async -> (metas: [MetaTitulo], activo: Bool) {
        guard !titulos.isEmpty else { return ([], false) }
        restaurarGalleta()
        var salida: [MetaTitulo] = []
        var activo = false
        // Sin sesión el servidor acorta la tanda a 40. Pedir de 40 en 40
        // vale igual con lista propia y con acceso del proveedor.
        let tanda = 40
        var indice = 0
        while indice < titulos.count {
            let trozo = Array(titulos[indice..<min(indice + tanda, titulos.count)])
            indice += tanda
            do {
                let (datos, respuesta) = try await pedir("/api/meta", metodo: "POST", json: MetadatosTmdb.cuerpoMeta(trozo))
                let codigo = (respuesta as? HTTPURLResponse)?.statusCode ?? 0
                guard (200..<300).contains(codigo),
                      let json = try? JSONSerialization.jsonObject(with: datos)
                else { continue }
                activo = activo || MetadatosTmdb.activo(desde: json)
                salida.append(contentsOf: MetadatosTmdb.metas(desde: json))
            } catch {
                /* Sin TMDB, la portada se queda como estaba */
            }
        }
        return (salida, activo)
    }

    /// El reparto con cara. Vacío si TMDB no lo sabe: la ficha enseña
    /// entonces los nombres del panel.
    func reparto(de titulo: Titulo) async -> [ActorReparto] {
        restaurarGalleta()
        do {
            let (datos, respuesta) = try await pedir("/api/reparto", metodo: "POST", json: MetadatosTmdb.cuerpoReparto(titulo))
            let codigo = (respuesta as? HTTPURLResponse)?.statusCode ?? 0
            guard (200..<300).contains(codigo),
                  let json = try? JSONSerialization.jsonObject(with: datos)
            else { return [] }
            return MetadatosTmdb.actores(desde: json)
        } catch {
            return []
        }
    }

    // MARK: - Red

    private func pedir(_ ruta: String, metodo: String, json: Any? = nil) async throws -> (Data, URLResponse) {
        guard let url = URL(string: ruta, relativeTo: Self.casa) else {
            throw FalloApp.mensaje("Ruta inválida")
        }
        var peticion = URLRequest(url: url)
        peticion.httpMethod = metodo
        peticion.setValue("application/json", forHTTPHeaderField: "Accept")
        if let json {
            peticion.setValue("application/json", forHTTPHeaderField: "Content-Type")
            peticion.httpBody = try JSONSerialization.data(withJSONObject: json)
        }
        if let galleta = Llavero.leer("galleta") {
            peticion.setValue(galleta, forHTTPHeaderField: "Cookie")
        }
        return try await sesion.data(for: peticion)
    }

    private func exigirOK(_ respuesta: URLResponse, datos: Data) throws {
        let codigo = (respuesta as? HTTPURLResponse)?.statusCode ?? 0
        guard (200..<300).contains(codigo) else {
            if let json = try? objeto(datos), let error = json["error"] as? String, !error.isEmpty {
                throw FalloApp.mensaje(error)
            }
            throw FalloApp.mensaje("El servidor respondió \(codigo)")
        }
    }

    private func objeto(_ datos: Data) throws -> [String: Any] {
        let json = try JSONSerialization.jsonObject(with: datos)
        guard let objeto = json as? [String: Any] else {
            throw FalloApp.mensaje("Respuesta inesperada")
        }
        return objeto
    }

    private func galletaActual() -> String? {
        let cookies = HTTPCookieStorage.shared.cookies(for: Self.casa) ?? []
        guard let sesion = cookies.first(where: { $0.name == "xp_customer" }) else { return nil }
        return "xp_customer=\(sesion.value)"
    }

    private func restaurarGalleta() {
        guard HTTPCookieStorage.shared.cookies(for: Self.casa)?.contains(where: { $0.name == "xp_customer" }) != true,
              let guardada = Llavero.leer("galleta"),
              let valor = guardada.split(separator: "=").last
        else { return }
        var props: [HTTPCookiePropertyKey: Any] = [
            .name: "xp_customer",
            .value: String(valor),
            .domain: "totalplayer.app",
            .path: "/",
        ]
        props[.secure] = true
        if let cookie = HTTPCookie(properties: props) {
            HTTPCookieStorage.shared.setCookie(cookie)
        }
    }

    private static func visto(desde fila: [String: Any]) -> Visto? {
        guard let llave = fila["llave"] as? String else { return nil }
        return Visto(
            llave: llave,
            titulo: fila["titulo"] as? String ?? "",
            cartel: fila["cartel"] as? String ?? "",
            clase: fila["clase"] as? String ?? "",
            idStream: fila["idStream"] as? String ?? "",
            extensionContenedor: fila["extension"] as? String ?? "",
            serieId: fila["serieId"] as? String ?? "",
            temporada: fila["temporada"] as? Int ?? 0,
            episodio: fila["episodio"] as? Int ?? 0,
            segundo: fila["segundo"] as? Double ?? 0,
            duracion: fila["duracion"] as? Double ?? 0
        )
    }
}
