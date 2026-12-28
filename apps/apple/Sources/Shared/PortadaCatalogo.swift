import Foundation

/// Las filas de Cine y Series, con el mismo criterio que la web y Android
/// (`lib/portada.ts`). No se inventa «tendencia» ni «más vistas»: nadie nos
/// dice qué se está viendo. Lo que hay es la nota, la fecha de alta y las
/// carpetas. El fondo, la sinopsis en español y los géneros los pone TMDB
/// cuando `/api/meta` los conoce; si no, se queda lo del panel.
enum PortadaCatalogo {
    struct Fila: Identifiable {
        var id: String { titulo }
        var titulo: String
        var items: [Titulo]
        var numerada = false
        var escaparate = false
        var categoriaId = ""
    }

    /// Cuántas carpetas entran en la portada. Igual que `lib/portada.ts`.
    private static let carpetasEnPortada = 6
    /// Cuántos títulos por fila de carpeta.
    private static let porFila = 20
    /// Candidatos de una fila de escaparate, para luego quedarse con diez.
    private static let candidatosPorFila = 30

    static func armar(titulos: [Titulo], categorias: [Categoria], hoy: Int = anioActual()) -> [Fila] {
        guard !titulos.isEmpty else { return [] }
        var filas: [Fila] = []

        // El filtro de año va después de quedarse con quien tiene carátula.
        // Si no, ocho estrenos sin imagen tapan la fila aunque el resto del
        // catálogo sí se pueda enseñar: eso se vio al revisar un panel real
        // cuyas altas nuevas llegaban sin `stream_icon`.
        let valoradas = sinRepetir(
            soloDeAhora(titulos.filter { tieneArte($0) && numero($0.nota) > 0 }, hoy: hoy)
                .sorted { numero($0.nota) == numero($1.nota) ? $0.alta > $1.alta : numero($0.nota) > numero($1.nota) }
        ).prefix(candidatosPorFila)
        if valoradas.count >= 4 {
            filas.append(Fila(titulo: "Mejor valoradas", items: Array(valoradas), numerada: true, escaparate: true))
        }

        let recientes = sinRepetir(
            titulos.filter { tieneArte($0) && $0.alta > 0 }.sorted { $0.alta > $1.alta }
        ).prefix(candidatosPorFila)
        if recientes.count >= 4 {
            filas.append(Fila(titulo: "Añadidas recientemente", items: Array(recientes), escaparate: true))
        }

        var carpetas = 0
        for categoria in categorias {
            if carpetas >= carpetasEnPortada { break }
            let suyos = sinRepetir(titulos.filter { $0.categoriaId == categoria.id })
            if suyos.isEmpty { continue }
            filas.append(Fila(titulo: categoria.nombre, items: Array(suyos.prefix(porFila)), categoriaId: categoria.id))
            carpetas += 1
        }
        return filas
    }

    /// Candidatos al banner, en el orden de `candidatosDestacado` de la web.
    static func candidatosDestacado(de titulos: [Titulo], hoy: Int = anioActual()) -> [Titulo] {
        sinRepetir(titulos.filter { tieneArte($0) })
            .sorted {
                if luce($0, hoy: hoy) != luce($1, hoy: hoy) { return luce($0, hoy: hoy) > luce($1, hoy: hoy) }
                if numero($0.nota) != numero($1.nota) { return numero($0.nota) > numero($1.nota) }
                return $0.alta > $1.alta
            }
    }

    static func destacado(de titulos: [Titulo], hoy: Int = anioActual()) -> Titulo? {
        candidatosDestacado(de: titulos, hoy: hoy).first ?? titulos.first
    }

    static func similares(a titulo: Titulo, en titulos: [Titulo]) -> [Titulo] {
        sinRepetir(titulos.filter { $0.id != titulo.id && $0.categoriaId == titulo.categoriaId }).prefix(12).map { $0 }
    }

    static func anioActual() -> Int {
        Calendar.current.component(.year, from: Date())
    }

    /// La llave con la que se pregunta a TMDB. Tiene que coincidir con
    /// `llaveTmdb` de `lib/portada.ts` y `llaveDe` de `lib/tmdb.ts`.
    static func llaveTmdb(_ titulo: Titulo) -> String {
        "\(titulo.clase == .serie ? "s" : "p"):\(llaveDeTitulo(titulo.nombre)):\(titulo.anio)"
    }

    /// El título, mejorado con lo que sepa TMDB. El nombre y la carátula
    /// del proveedor mandan; lo demás lo pone TMDB si lo tiene.
    static func conMeta(_ titulo: Titulo, _ meta: MetaTitulo?) -> Titulo {
        guard let meta else { return titulo }
        var copia = titulo
        if copia.cartel.isEmpty { copia.cartel = meta.cartel }
        if !meta.fondo.isEmpty { copia.fondo = meta.fondo }
        if !meta.sinopsis.isEmpty { copia.sinopsis = meta.sinopsis }
        if !meta.generos.isEmpty { copia.generos = meta.generos }
        if meta.nota > 0 {
            let redondeada = (meta.nota * 10).rounded() / 10
            copia.nota = String(format: "%.1f", locale: Locale(identifier: "en_US_POSIX"), redondeada)
        }
        copia.votos = meta.votos
        if copia.anio.isEmpty { copia.anio = meta.anio }
        return copia
    }

    /// «2026 · ★ 8,2 · Terror», con lo que haya.
    static func datosDe(_ titulo: Titulo) -> String {
        var partes: [String] = []
        if !titulo.anio.isEmpty { partes.append(titulo.anio) }
        if numero(titulo.nota) > 0 {
            partes.append("★ \(titulo.nota.replacingOccurrences(of: ".", with: ","))")
        }
        if !titulo.generos.isEmpty { partes.append(titulo.generos) }
        if !titulo.duracion.isEmpty {
            // El espacio normal partía «46 min/ep» y dejaba «min/ep» sola
            // debajo del banner de Series.
            partes.append(titulo.duracion.replacingOccurrences(of: " ", with: "\u{00A0}"))
        }
        return partes.joined(separator: "   ·   ")
    }

    /// Títulos únicos de las filas, para pedir `/api/meta` de una tanda.
    static func titulosDePortada(peliculas: [Titulo], series: [Titulo], categoriasCine: [Categoria], categoriasSeries: [Categoria]) -> [Titulo] {
        var vistos = Set<String>()
        var salida: [Titulo] = []
        let filas = armar(titulos: peliculas, categorias: categoriasCine) + armar(titulos: series, categorias: categoriasSeries)
        let extras = [destacado(de: peliculas), destacado(de: series)].compactMap { $0 }
        for titulo in filas.flatMap(\.items) + extras {
            let llave = llaveTmdb(titulo)
            if vistos.contains(llave) { continue }
            vistos.insert(llave)
            salida.append(titulo)
        }
        return salida
    }

    private static func tieneArte(_ titulo: Titulo) -> Bool {
        !titulo.cartel.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            || !titulo.fondo.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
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
        if !titulo.fondo.isEmpty { puntos += 2 }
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
            let llave = llaveDeTitulo(titulo.nombre)
            if !llave.isEmpty, vistos.contains(llave) { continue }
            if !llave.isEmpty { vistos.insert(llave) }
            salida.append(titulo)
        }
        return salida
    }

    /// Igual que `llaveDeTitulo` de la web: sin tildes, sin adornos y
    /// sin signos. «30 (2007)» y «30 (2007) HD» acaban las dos en «302007».
    static func llaveDeTitulo(_ nombre: String) -> String {
        nombre.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: Locale(identifier: "es"))
            .lowercased()
            .replacingOccurrences(
                of: #"\b(4k|uhd|fhd|hd|sd|hdr|dolby|atmos|latino|castellano|espanol|vose|imax|remux|webdl|web-dl|bluray)\b"#,
                with: " ",
                options: .regularExpression
            )
            .replacingOccurrences(of: #"[^a-z0-9]+"#, with: "", options: .regularExpression)
    }

    /// Alias para el código que ya llamaba a `llave`.
    static func llave(_ nombre: String) -> String { llaveDeTitulo(nombre) }
}
