import Foundation

/// Las filas de Cine y Series, con el mismo criterio que la web y Android
/// (`lib/portada.ts`). No se inventa «tendencia» ni «más vistas»: nadie nos
/// dice qué se está viendo. Lo que hay es la nota del panel, la fecha de
/// alta y las carpetas.
enum PortadaCatalogo {
    struct Fila: Identifiable {
        var id: String { titulo }
        var titulo: String
        var items: [Titulo]
        var numerada = false
        var categoriaId = ""
    }

    static func armar(titulos: [Titulo], categorias: [Categoria], hoy: Int = anioActual()) -> [Fila] {
        guard !titulos.isEmpty else { return [] }
        var filas: [Fila] = []

        let valoradas = sinRepetir(
            soloDeAhora(titulos, hoy: hoy)
                .filter { !$0.cartel.isEmpty && numero($0.nota) > 0 }
                .sorted { numero($0.nota) == numero($1.nota) ? $0.alta > $1.alta : numero($0.nota) > numero($1.nota) }
        ).prefix(10)
        if valoradas.count >= 4 {
            filas.append(Fila(titulo: "Mejor valoradas", items: Array(valoradas), numerada: true))
        }

        let recientes = sinRepetir(
            titulos.filter { !$0.cartel.isEmpty && $0.alta > 0 }.sorted { $0.alta > $1.alta }
        ).prefix(16)
        if recientes.count >= 4 {
            filas.append(Fila(titulo: "Añadidas recientemente", items: Array(recientes)))
        }

        var carpetas = 0
        for categoria in categorias {
            if carpetas >= 8 { break }
            let suyos = sinRepetir(titulos.filter { $0.categoriaId == categoria.id })
            if suyos.isEmpty { continue }
            filas.append(Fila(titulo: categoria.nombre, items: Array(suyos.prefix(16)), categoriaId: categoria.id))
            carpetas += 1
        }
        return filas
    }

    static func destacado(de titulos: [Titulo], hoy: Int = anioActual()) -> Titulo? {
        titulos
            .filter { !$0.cartel.isEmpty }
            .sorted { luce($0, hoy: hoy) == luce($1, hoy: hoy) ? numero($0.nota) > numero($1.nota) : luce($0, hoy: hoy) > luce($1, hoy: hoy) }
            .first ?? titulos.first
    }

    static func similares(a titulo: Titulo, en titulos: [Titulo]) -> [Titulo] {
        sinRepetir(titulos.filter { $0.id != titulo.id && $0.categoriaId == titulo.categoriaId }).prefix(12).map { $0 }
    }

    static func anioActual() -> Int {
        Calendar.current.component(.year, from: Date())
    }

    private static func soloDeAhora(_ titulos: [Titulo], hoy: Int) -> [Titulo] {
        let nuevos = titulos.filter { anio($0) >= hoy - 2 }
        return nuevos.count >= 8 ? nuevos : titulos
    }

    private static func luce(_ titulo: Titulo, hoy: Int) -> Int {
        var puntos = 0
        if anio(titulo) >= hoy - 2 { puntos += 12 }
        if titulo.sinopsis.count > 60 { puntos += 4 }
        else if !titulo.sinopsis.isEmpty { puntos += 2 }
        if numero(titulo.nota) > 0 { puntos += 2 }
        if !titulo.anio.isEmpty { puntos += 1 }
        if !titulo.generos.isEmpty { puntos += 1 }
        return puntos
    }

    private static func anio(_ titulo: Titulo) -> Int {
        Int(titulo.anio.prefix(4)) ?? 0
    }

    private static func numero(_ nota: String) -> Double {
        Double(nota.replacingOccurrences(of: ",", with: ".")) ?? 0
    }

    /// El mismo título en dos carpetas no puede salir dos veces en una fila.
    /// El año no se quita: «Alien (1979)» y «Alien (2017)» no son la misma.
    static func sinRepetir(_ titulos: [Titulo]) -> [Titulo] {
        var vistos = Set<String>()
        var salida: [Titulo] = []
        for titulo in titulos {
            let llave = llave(titulo.nombre)
            if vistos.contains(llave) { continue }
            vistos.insert(llave)
            salida.append(titulo)
        }
        return salida
    }

    static func llave(_ nombre: String) -> String {
        nombre.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: Locale(identifier: "es"))
            .lowercased()
            .replacingOccurrences(of: #"\b(4k|uhd|fhd|hd|sd|hdr)\b"#, with: "", options: .regularExpression)
            .replacingOccurrences(of: #"[^a-z0-9]+"#, with: " ", options: .regularExpression)
            .trimmingCharacters(in: .whitespaces)
    }
}
