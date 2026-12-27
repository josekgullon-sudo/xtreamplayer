import Foundation

/// Lee una lista M3U sin salir a la red.
///
/// El parser vive aparte del cliente HTTP para poder probarlo sin un
/// servidor delante. Una lista real trae atributos rotos, comas dentro del
/// nombre, BOM, CRLF y canales sin grupo: si eso tira la aplicación, el
/// fallo aparece el día que alguien pega su lista, no aquí.
enum AnalizadorM3U {
    static func analizar(_ texto: String) -> [EntradaM3U] {
        var entradas: [EntradaM3U] = []
        var pendiente: EntradaM3U?

        // El BOM y los CRLF de Windows no pueden comerse el primer canal
        // ni dejar un retorno de carro pegado a la URL.
        let limpio = texto.replacingOccurrences(of: "\u{FEFF}", with: "")
        for lineaCruda in limpio.split(omittingEmptySubsequences: false, whereSeparator: \.isNewline) {
            let linea = lineaCruda.trimmingCharacters(in: .whitespacesAndNewlines)
            if linea.isEmpty { continue }
            if linea.uppercased().hasPrefix("#EXTINF") {
                pendiente = leerInfo(linea)
                continue
            }
            if linea.uppercased().hasPrefix("#EXTGRP:") {
                if var actual = pendiente {
                    actual.grupo = String(linea.dropFirst(8)).trimmingCharacters(in: .whitespaces)
                    pendiente = actual
                }
                continue
            }
            if linea.hasPrefix("#") { continue }
            var info = pendiente ?? EntradaM3U(nombre: "", logo: "", grupo: "", epg: "", url: "")
            if info.nombre.isEmpty { info.nombre = nombreDesdeURL(linea) }
            info.url = linea
            if info.grupo.isEmpty { info.grupo = "General" }
            entradas.append(info)
            pendiente = nil
        }
        return entradas
    }

    /// Conservado para las pruebas antiguas y para quien solo quiera canales.
    static func canales(de texto: String) -> [Canal] {
        analizar(texto).enumerated().map { indice, entrada in
            Canal(
                id: "m3u-\(indice)-\(entrada.nombre)",
                nombre: entrada.nombre,
                logo: entrada.logo,
                categoriaId: entrada.grupo,
                epgId: entrada.epg,
                urlPropia: entrada.url
            )
        }
    }

    static func categorias(de canales: [Canal]) -> [Categoria] {
        var cuentas: [String: Int] = [:]
        var orden: [String] = []
        for canal in canales {
            if cuentas[canal.categoriaId] == nil { orden.append(canal.categoriaId) }
            cuentas[canal.categoriaId, default: 0] += 1
        }
        return orden.map { Categoria(id: $0, nombre: $0, cuantos: cuentas[$0] ?? 0) }
    }

    static func categorias(de titulos: [Titulo]) -> [Categoria] {
        var cuentas: [String: Int] = [:]
        var orden: [String] = []
        for titulo in titulos {
            if cuentas[titulo.categoriaId] == nil { orden.append(titulo.categoriaId) }
            cuentas[titulo.categoriaId, default: 0] += 1
        }
        return orden.map { Categoria(id: $0, nombre: $0, cuantos: cuentas[$0] ?? 0) }
    }

    private static func leerInfo(_ linea: String) -> EntradaM3U {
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
        return EntradaM3U(
            nombre: nombre.isEmpty ? "Canal" : nombre,
            logo: logo,
            grupo: grupo,
            epg: epg,
            url: ""
        )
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

    /// Acepta `clave="valor"` y `clave=valor`, que es lo que mandan
    /// muchos paneles cuando el logotipo no lleva espacios.
    private static func atributo(_ clave: String, en linea: String) -> String {
        let minus = linea.lowercased()
        let marca = clave.lowercased() + "="
        guard let inicio = minus.range(of: marca) else { return "" }
        let resto = linea[inicio.upperBound...]
        if resto.first == "\"" {
            let cuerpo = resto.dropFirst()
            guard let fin = cuerpo.firstIndex(of: "\"") else { return "" }
            return String(cuerpo[..<fin])
        }
        let fin = resto.firstIndex(where: { $0 == " " || $0 == "," }) ?? resto.endIndex
        return String(resto[..<fin])
    }

    private static func nombreDesdeURL(_ url: String) -> String {
        guard let trozo = url.split(separator: "/").last else { return "Canal" }
        let sinQuery = trozo.split(separator: "?").first.map(String.init) ?? String(trozo)
        return sinQuery.replacingOccurrences(
            of: #"\.(m3u8?|ts|mp4|mkv|avi|webm|flv|mov|m4v)$"#,
            with: "",
            options: [.regularExpression, .caseInsensitive]
        )
    }
}
