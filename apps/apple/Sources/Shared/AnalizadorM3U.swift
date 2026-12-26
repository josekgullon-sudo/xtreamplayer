import Foundation

/// Lee una lista M3U sin salir a la red.
///
/// El parser vive aparte del cliente HTTP para poder probarlo con `swift test`
/// y con las pruebas del target, sin un servidor delante. Una lista real trae
/// atributos rotos, comas dentro del nombre y canales sin grupo: si eso tira
/// la aplicación, el fallo aparece el día que alguien pega su lista, no aquí.
enum AnalizadorM3U {
    static func analizar(_ texto: String) -> [Canal] {
        var canales: [Canal] = []
        var pendiente: (nombre: String, logo: String, grupo: String, epg: String)?

        for lineaCruda in texto.split(whereSeparator: \.isNewline) {
            let linea = lineaCruda.trimmingCharacters(in: .whitespacesAndNewlines)
            if linea.isEmpty { continue }
            if linea.hasPrefix("#EXTINF:") {
                pendiente = leerInfo(linea)
                continue
            }
            if linea.hasPrefix("#") { continue }
            guard let info = pendiente else { continue }
            let grupo = info.grupo.isEmpty ? "General" : info.grupo
            canales.append(
                Canal(
                    id: "m3u-\(canales.count)-\(info.nombre)",
                    nombre: info.nombre,
                    logo: info.logo,
                    categoriaId: grupo,
                    epgId: info.epg,
                    urlPropia: linea
                )
            )
            pendiente = nil
        }
        return canales
    }

    static func categorias(de canales: [Canal]) -> [Categoria] {
        var vistas = Set<String>()
        var salida: [Categoria] = []
        for canal in canales where !vistas.contains(canal.categoriaId) {
            vistas.insert(canal.categoriaId)
            salida.append(Categoria(id: canal.categoriaId, nombre: canal.categoriaId))
        }
        return salida
    }

    private static func leerInfo(_ linea: String) -> (nombre: String, logo: String, grupo: String, epg: String) {
        let logo = atributo("tvg-logo", en: linea)
        let grupo = atributo("group-title", en: linea)
        let epg = atributo("tvg-id", en: linea)
        let nombre: String
        // La primera coma fuera de comillas separa los atributos del nombre.
        // La última no vale: «Noticias, edición tarde» lleva coma en el
        // propio nombre, y un group-title también puede llevarla dentro
        // de las comillas.
        if let coma = primeraComaFueraDeComillas(linea) {
            nombre = String(linea[linea.index(after: coma)...]).trimmingCharacters(in: .whitespaces)
        } else {
            nombre = atributo("tvg-name", en: linea)
        }
        return (nombre.isEmpty ? "Canal" : nombre, logo, grupo, epg)
    }

    private static func primeraComaFueraDeComillas(_ linea: String) -> String.Index? {
        var dentro = false
        var indice = linea.startIndex
        while indice < linea.endIndex {
            let caracter = linea[indice]
            if caracter == "\"" {
                dentro.toggle()
            } else if caracter == "," && !dentro {
                return indice
            }
            indice = linea.index(after: indice)
        }
        return nil
    }

    private static func atributo(_ clave: String, en linea: String) -> String {
        let marca = clave + "=\""
        guard let inicio = linea.range(of: marca) else { return "" }
        let resto = linea[inicio.upperBound...]
        guard let fin = resto.firstIndex(of: "\"") else { return "" }
        return String(resto[..<fin])
    }
}
