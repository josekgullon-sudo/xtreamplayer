import Foundation

/// Lectura de `/api/meta` y `/api/reparto`. El servidor es el mismo que usan
/// la web y Android: TMDB se pregunta una vez y se guarda para todos.
enum MetadatosTmdb {
    static func metas(desde json: Any) -> [MetaTitulo] {
        let objeto = json as? [String: Any]
        let filas = objeto?["meta"] as? [[String: Any]] ?? []
        return filas.compactMap { fila in
            let llave = texto(fila["llave"])
            guard !llave.isEmpty else { return nil }
            return MetaTitulo(
                llave: llave,
                fondo: texto(fila["fondo"]),
                cartel: texto(fila["cartel"]),
                sinopsis: texto(fila["sinopsis"]),
                nota: numero(fila["nota"]),
                votos: Int(numero(fila["votos"])),
                generos: texto(fila["generos"]),
                anio: texto(fila["anio"])
            )
        }
    }

    static func activo(desde json: Any) -> Bool {
        (json as? [String: Any])?["activo"] as? Bool ?? false
    }

    static func actores(desde json: Any) -> [ActorReparto] {
        let objeto = json as? [String: Any]
        let filas = objeto?["reparto"] as? [[String: Any]] ?? []
        return filas.compactMap { fila in
            let nombre = texto(fila["nombre"]).trimmingCharacters(in: .whitespacesAndNewlines)
            guard !nombre.isEmpty else { return nil }
            return ActorReparto(
                nombre: nombre,
                personaje: texto(fila["personaje"]),
                foto: texto(fila["foto"])
            )
        }
    }

    /// Cuerpo de `/api/meta`: solo lo que se va a enseñar, nunca el catálogo.
    static func cuerpoMeta(_ titulos: [Titulo]) -> [String: Any] {
        [
            "titulos": titulos.map { titulo in
                [
                    "nombre": titulo.nombre,
                    "anio": titulo.anio,
                    "serie": titulo.clase == .serie,
                ] as [String: Any]
            },
        ]
    }

    static func cuerpoReparto(_ titulo: Titulo) -> [String: Any] {
        [
            "nombre": titulo.nombre,
            "anio": titulo.anio,
            "serie": titulo.clase == .serie,
        ]
    }

    private static func texto(_ valor: Any?) -> String {
        if let s = valor as? String { return s }
        if let n = valor as? NSNumber { return n.stringValue }
        if let i = valor as? Int { return String(i) }
        if let d = valor as? Double { return String(d) }
        return ""
    }

    private static func numero(_ valor: Any?) -> Double {
        if let d = valor as? Double { return d }
        if let i = valor as? Int { return Double(i) }
        if let n = valor as? NSNumber { return n.doubleValue }
        if let s = valor as? String { return Double(s.replacingOccurrences(of: ",", with: ".")) ?? 0 }
        return 0
    }
}
