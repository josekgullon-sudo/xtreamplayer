import Foundation
import Combine

/// Estado de la aplicación: quién ha entrado y qué catálogo hay cargado.
@MainActor
final class SesionApp: ObservableObject {
    @Published var origen: OrigenLista?
    @Published var marca = ""
    @Published var canales: [Canal] = []
    @Published var categoriasDirecto: [Categoria] = []
    @Published var peliculas: [Titulo] = []
    @Published var series: [Titulo] = []
    @Published var categoriasCine: [Categoria] = []
    @Published var categoriasSeries: [Categoria] = []
    @Published var vistos: [Visto] = []
    @Published var favoritos: Set<String> = []
    @Published var cargando = false
    @Published var etapaCarga = ""
    @Published var aviso = ""
    @Published var reproduciendo: PedidoReproduccion?
    @Published var episodiosM3U: [String: [Episodio]] = [:]
    /// Lo que TMDB ya ha contestado, por `llaveTmdb`. Vacío si no hay clave
    /// o si todavía no ha llegado: la pantalla pinta lo del panel mientras.
    @Published var metaPorLlave: [String: MetaTitulo] = [:]
    @Published var hayTmdb = false
    /// Cuántas fichas hay apiladas. La cápsula de pestañas se oculta mientras
    /// haya alguna: si no, tapa el reparto y el primer episodio.
    @Published var fichasAbiertas = 0

    var ocultarPestanas: Bool { fichasAbiertas > 0 }

    func entrarEnFicha() { fichasAbiertas += 1 }

    func salirDeFicha() { fichasAbiertas = max(0, fichasAbiertas - 1) }

    private let claveFavoritos = "favoritos.v1"
    private let claveOrigen = "origen.v1"
    private var repartosPorLlave: [String: [ActorReparto]] = [:]
    private var enriqueciendo = false

    init() {
        favoritos = Set(UserDefaults.standard.stringArray(forKey: claveFavoritos) ?? [])
        if let crudo = UserDefaults.standard.string(forKey: claveOrigen) {
            origen = OrigenLista(rawValue: crudo)
        }
        if VistaPrevia.activa {
            VistaPrevia.sembrar(en: self)
        }
    }

    var dentro: Bool { origen != nil }

    func llaveAparato() -> String {
        if let existente = Llavero.leer("aparato"), !existente.isEmpty { return existente }
        let nueva = UUID().uuidString
        Llavero.guardar(nueva, cuenta: "aparato")
        return nueva
    }

    func entrarProveedor(usuario: String, clave: String) async {
        cargando = true
        aviso = ""
        etapaCarga = "Entrando…"
        defer { cargando = false; etapaCarga = "" }
        do {
            #if os(tvOS)
            let plataforma = "tvos"
            #else
            let plataforma = "ios"
            #endif
            try await ClienteCasa.compartido.entrar(
                usuario: usuario,
                clave: clave,
                aparato: llaveAparato(),
                plataforma: plataforma
            )
            let yo = try await ClienteCasa.compartido.yo()
            marca = yo.marca
            origen = .gestionada
            UserDefaults.standard.set(OrigenLista.gestionada.rawValue, forKey: claveOrigen)
            // La contraseña del proveedor no se guarda: con la galleta basta
            // para volver a pedir el catálogo, y la línea no está en el aparato.
            Llavero.guardar(usuario, cuenta: "usuario")
            await cargarCatalogo(tipoGestionado: yo.tipo)
        } catch {
            aviso = error.localizedDescription
        }
    }

    func entrarListaPropia(servidor: String, usuario: String, clave: String) async {
        let creds = CredencialesPropias(servidor: servidor, usuario: usuario, clave: clave, urlM3U: "")
        guardarCredenciales(creds)
        origen = .xtreamPropio
        UserDefaults.standard.set(OrigenLista.xtreamPropio.rawValue, forKey: claveOrigen)
        await cargarCatalogo(tipoGestionado: "xtream")
    }

    func entrarM3U(_ url: String) async {
        let limpia = url.trimmingCharacters(in: .whitespacesAndNewlines)
        // Un get.php con usuario y contraseña es Xtream. La web ya lo
        // convierte; si aquí se trata como M3U, cine y series no aparecen
        // en sus pestañas aunque la lista las traiga.
        if EnlaceLista.pareceGetPhp(limpia), let creds = EnlaceLista.credencialesXtream(desde: limpia) {
            await entrarListaPropia(servidor: creds.servidor, usuario: creds.usuario, clave: creds.clave)
            return
        }
        let creds = CredencialesPropias(servidor: "", usuario: "", clave: "", urlM3U: limpia)
        guardarCredenciales(creds)
        origen = .m3uPropio
        UserDefaults.standard.set(OrigenLista.m3uPropio.rawValue, forKey: claveOrigen)
        await cargarCatalogo(tipoGestionado: "m3u")
    }

    func reanudarSiHaySesion() async {
        if VistaPrevia.activa { return }
        guard let origen else { return }
        if origen == .gestionada {
            do {
                let yo = try await ClienteCasa.compartido.yo()
                marca = yo.marca
                await cargarCatalogo(tipoGestionado: yo.tipo)
            } catch {
                aviso = error.localizedDescription
            }
        } else {
            // Una lista ya guardada como M3U puede ser un get.php. Se
            // reabre como Xtream sin pedir que el usuario la vuelva a pegar.
            if origen == .m3uPropio,
               let guardada = leerCredenciales(),
               EnlaceLista.pareceGetPhp(guardada.urlM3U),
               let creds = EnlaceLista.credencialesXtream(desde: guardada.urlM3U)
            {
                await entrarListaPropia(servidor: creds.servidor, usuario: creds.usuario, clave: creds.clave)
                return
            }
            await cargarCatalogo(tipoGestionado: origen == .m3uPropio ? "m3u" : "xtream")
        }
    }

    func cerrar() async {
        if origen == .gestionada { await ClienteCasa.compartido.salir() }
        Llavero.borrar("credenciales")
        Llavero.borrar("usuario")
        origen = nil
        canales = []
        peliculas = []
        series = []
        categoriasDirecto = []
        categoriasCine = []
        categoriasSeries = []
        episodiosM3U = [:]
        vistos = []
        metaPorLlave = [:]
        hayTmdb = false
        repartosPorLlave = [:]
        UserDefaults.standard.removeObject(forKey: claveOrigen)
    }

    func alternarFavorito(_ llave: String) {
        if favoritos.contains(llave) { favoritos.remove(llave) } else { favoritos.insert(llave) }
        UserDefaults.standard.set(Array(favoritos), forKey: claveFavoritos)
    }

    func cargarCatalogo(tipoGestionado: String) async {
        if VistaPrevia.activa { return }
        cargando = true
        aviso = ""
        etapaCarga = "Descargando la lista…"
        defer { cargando = false; etapaCarga = "" }
        do {
            if origen == .m3uPropio || (origen == .gestionada && tipoGestionado == "m3u") {
                let texto: String
                if origen == .gestionada {
                    texto = try await ClienteCasa.compartido.listaM3U()
                } else {
                    texto = try await descargarM3U()
                }
                etapaCarga = "Clasificando canales, cine y series…"
                let entradas = await Task.detached(priority: .userInitiated) {
                    AnalizadorM3U.analizar(texto)
                }.value
                aplicar(ClasificadorM3U.clasificar(entradas))
            } else if origen == .gestionada {
                etapaCarga = "Cargando directo, cine y series…"
                // Cada bloque por su lado: si el VOD tarda o el panel lo
                // manda raro, el directo que ya llegó no se tira. En la
                // compilación 14 un fallo de cine dejaba también las series
                // sin pintar, aunque los canales sí se vieran.
                await cargarXtreamGestionado()
                vistos = (try? await ClienteCasa.compartido.leerVistos()) ?? []
            } else if let creds = leerCredenciales() {
                etapaCarga = "Cargando directo, cine y series…"
                await cargarXtreamPropio(creds)
            }
            if canales.isEmpty && peliculas.isEmpty && series.isEmpty && aviso.isEmpty {
                aviso = "La lista se ha abierto, pero no trae canales, películas ni series."
            }
        } catch {
            aviso = error.localizedDescription
        }
        // La portada ya se puede pintar con lo del panel. TMDB llega después
        // y refresca fondos, sinopsis y géneros, igual que en la web.
        Task { await enriquecerPortadas() }
    }

    private func cargarXtreamGestionado() async {
        async let cats = ClienteCasa.compartido.catalogoXtream(accion: "get_live_categories")
        async let vivos = ClienteCasa.compartido.catalogoXtream(accion: "get_live_streams")
        async let catsCine = ClienteCasa.compartido.catalogoXtream(accion: "get_vod_categories")
        async let cine = ClienteCasa.compartido.catalogoXtream(accion: "get_vod_streams")
        async let catsSerie = ClienteCasa.compartido.catalogoXtream(accion: "get_series_categories")
        async let listaSeries = ClienteCasa.compartido.catalogoXtream(accion: "get_series")
        let rVivos: Result<Any, Error>
        do { rVivos = .success(try await vivos) } catch { rVivos = .failure(error) }
        let rCats: Result<Any, Error>
        do { rCats = .success(try await cats) } catch { rCats = .failure(error) }
        let rCine: Result<Any, Error>
        do { rCine = .success(try await cine) } catch { rCine = .failure(error) }
        let rCatsCine: Result<Any, Error>
        do { rCatsCine = .success(try await catsCine) } catch { rCatsCine = .failure(error) }
        let rSeries: Result<Any, Error>
        do { rSeries = .success(try await listaSeries) } catch { rSeries = .failure(error) }
        let rCatsSerie: Result<Any, Error>
        do { rCatsSerie = .success(try await catsSerie) } catch { rCatsSerie = .failure(error) }
        await aplicarXtream(vivos: rVivos, cats: rCats, cine: rCine, catsCine: rCatsCine, listaSeries: rSeries, catsSerie: rCatsSerie)
    }

    private func cargarXtreamPropio(_ creds: CredencialesPropias) async {
        async let cats = ClienteXtream.pedir(servidor: creds.servidor, usuario: creds.usuario, clave: creds.clave, accion: "get_live_categories")
        async let vivos = ClienteXtream.pedir(servidor: creds.servidor, usuario: creds.usuario, clave: creds.clave, accion: "get_live_streams")
        async let catsCine = ClienteXtream.pedir(servidor: creds.servidor, usuario: creds.usuario, clave: creds.clave, accion: "get_vod_categories")
        async let cine = ClienteXtream.pedir(servidor: creds.servidor, usuario: creds.usuario, clave: creds.clave, accion: "get_vod_streams")
        async let catsSerie = ClienteXtream.pedir(servidor: creds.servidor, usuario: creds.usuario, clave: creds.clave, accion: "get_series_categories")
        async let listaSeries = ClienteXtream.pedir(servidor: creds.servidor, usuario: creds.usuario, clave: creds.clave, accion: "get_series")
        let rVivos: Result<Any, Error>
        do { rVivos = .success(try await vivos) } catch { rVivos = .failure(error) }
        let rCats: Result<Any, Error>
        do { rCats = .success(try await cats) } catch { rCats = .failure(error) }
        let rCine: Result<Any, Error>
        do { rCine = .success(try await cine) } catch { rCine = .failure(error) }
        let rCatsCine: Result<Any, Error>
        do { rCatsCine = .success(try await catsCine) } catch { rCatsCine = .failure(error) }
        let rSeries: Result<Any, Error>
        do { rSeries = .success(try await listaSeries) } catch { rSeries = .failure(error) }
        let rCatsSerie: Result<Any, Error>
        do { rCatsSerie = .success(try await catsSerie) } catch { rCatsSerie = .failure(error) }
        await aplicarXtream(vivos: rVivos, cats: rCats, cine: rCine, catsCine: rCatsCine, listaSeries: rSeries, catsSerie: rCatsSerie)
    }

    /// Aplica lo que haya llegado. Un bloque caído no borra los demás.
    private func aplicarXtream(
        vivos: Result<Any, Error>,
        cats: Result<Any, Error>,
        cine: Result<Any, Error>,
        catsCine: Result<Any, Error>,
        listaSeries: Result<Any, Error>,
        catsSerie: Result<Any, Error>
    ) async {
        var fallos: [String] = []
        switch vivos {
        case .success(let json): canales = LecturaCatalogo.canales(json)
        case .failure(let error): fallos.append(error.localizedDescription)
        }
        switch cine {
        case .success(let json): peliculas = LecturaCatalogo.titulos(json, clase: .pelicula)
        case .failure(let error): fallos.append(error.localizedDescription)
        }
        switch listaSeries {
        case .success(let json): series = LecturaCatalogo.titulos(json, clase: .serie)
        case .failure(let error): fallos.append(error.localizedDescription)
        }
        let catsDirecto = (try? cats.get()).map(LecturaCatalogo.categorias) ?? []
        let catsPelis = (try? catsCine.get()).map(LecturaCatalogo.categorias) ?? []
        let catsSeries = (try? catsSerie.get()).map(LecturaCatalogo.categorias) ?? []
        categoriasDirecto = LecturaCatalogo.conCuentas(catsDirecto, ids: canales.map(\.categoriaId))
        categoriasCine = LecturaCatalogo.conCuentas(catsPelis, ids: peliculas.map(\.categoriaId))
        categoriasSeries = LecturaCatalogo.conCuentas(catsSeries, ids: series.map(\.categoriaId))
        episodiosM3U = [:]
        if peliculas.isEmpty && series.isEmpty && !canales.isEmpty {
            aviso = fallos.first ?? "Los canales han cargado, pero el cine y las series no. Vuelve a entrar o revisa la lista."
        } else if let primero = fallos.first, canales.isEmpty && peliculas.isEmpty && series.isEmpty {
            aviso = primero
        }
    }

    func aplicar(_ catalogo: ClasificadorM3U.Catalogo) {
        canales = catalogo.canales
        peliculas = catalogo.peliculas
        series = catalogo.series
        categoriasDirecto = catalogo.categoriasDirecto
        categoriasCine = catalogo.categoriasCine
        categoriasSeries = catalogo.categoriasSeries
        episodiosM3U = catalogo.episodiosPorSerie
        Task { await enriquecerPortadas() }
    }

    /// Título con lo que TMDB sepa, o el mismo si todavía no ha llegado.
    func mejorado(_ titulo: Titulo) -> Titulo {
        PortadaCatalogo.conMeta(titulo, metaPorLlave[PortadaCatalogo.llaveTmdb(titulo)])
    }

    func enriquecerPortadas() async {
        if VistaPrevia.activa { return }
        guard !enriqueciendo else { return }
        enriqueciendo = true
        defer { enriqueciendo = false }
        let pedidos = PortadaCatalogo.titulosDePortada(
            peliculas: peliculas,
            series: series,
            categoriasCine: categoriasCine,
            categoriasSeries: categoriasSeries
        ).filter { metaPorLlave[PortadaCatalogo.llaveTmdb($0)] == nil }
        guard !pedidos.isEmpty else { return }
        let respuesta = await ClienteCasa.compartido.meta(de: pedidos)
        if respuesta.activo { hayTmdb = true }
        guard !respuesta.metas.isEmpty else { return }
        var siguiente = metaPorLlave
        for meta in respuesta.metas { siguiente[meta.llave] = meta }
        metaPorLlave = siguiente
        peliculas = peliculas.map { mejorado($0) }
        series = series.map { mejorado($0) }
    }

    func guia(de canal: Canal) async -> [ProgramaGuia] {
        do {
            let json: Any
            if origen == .gestionada {
                json = try await ClienteCasa.compartido.catalogoXtream(accion: "get_short_epg", extra: ["stream_id": canal.id, "limit": "4"])
            } else if let creds = leerCredenciales(), origen == .xtreamPropio {
                json = try await ClienteXtream.pedir(servidor: creds.servidor, usuario: creds.usuario, clave: creds.clave, accion: "get_short_epg", extra: ["stream_id": canal.id, "limit": "4"])
            } else {
                return []
            }
            return LecturaCatalogo.guia(json)
        } catch {
            return []
        }
    }

    func ficha(de titulo: Titulo) async -> Titulo {
        var base = mejorado(titulo)
        if origen != .m3uPropio && !VistaPrevia.activa {
            do {
                let json: Any
                let accion = titulo.clase == .serie ? "get_series_info" : "get_vod_info"
                let clave = titulo.clase == .serie ? "series_id" : "vod_id"
                if origen == .gestionada {
                    json = try await ClienteCasa.compartido.catalogoXtream(accion: accion, extra: [clave: titulo.id])
                    base = LecturaCatalogo.ficha(json, sobre: base)
                } else if let creds = leerCredenciales() {
                    json = try await ClienteXtream.pedir(servidor: creds.servidor, usuario: creds.usuario, clave: creds.clave, accion: accion, extra: [clave: titulo.id])
                    base = LecturaCatalogo.ficha(json, sobre: base)
                }
            } catch {
                /* Sin ficha del panel, se sigue con lo del listado */
            }
        }
        if VistaPrevia.activa { return base }
        // Un título suelto: la ficha pide su fondo y su sinopsis aunque no
        // estuviera en la portada.
        if metaPorLlave[PortadaCatalogo.llaveTmdb(base)] == nil {
            let respuesta = await ClienteCasa.compartido.meta(de: [base])
            if respuesta.activo { hayTmdb = true }
            if let meta = respuesta.metas.first {
                metaPorLlave[meta.llave] = meta
            }
        }
        return mejorado(base)
    }

    func reparto(de titulo: Titulo) async -> [ActorReparto] {
        if VistaPrevia.activa { return VistaPrevia.reparto(de: titulo) }
        let llave = PortadaCatalogo.llaveTmdb(titulo)
        if let ya = repartosPorLlave[llave] { return ya }
        let gente = await ClienteCasa.compartido.reparto(de: titulo)
        repartosPorLlave[llave] = gente
        if !gente.isEmpty { hayTmdb = true }
        return gente
    }

    func episodios(de serie: Titulo) async -> [Episodio] {
        if let locales = episodiosM3U[serie.id], !locales.isEmpty { return locales }
        do {
            let json: Any
            if origen == .gestionada {
                json = try await ClienteCasa.compartido.catalogoXtream(accion: "get_series_info", extra: ["series_id": serie.id])
            } else if let creds = leerCredenciales() {
                json = try await ClienteXtream.pedir(servidor: creds.servidor, usuario: creds.usuario, clave: creds.clave, accion: "get_series_info", extra: ["series_id": serie.id])
            } else {
                return []
            }
            return LecturaCatalogo.episodios(json)
        } catch {
            aviso = error.localizedDescription
            return []
        }
    }

    func abrir(canal: Canal) async {
        await abrirPedido(
            titulo: canal.nombre,
            claseAPI: "live",
            claseLocal: .directo,
            id: canal.id,
            ext: "m3u8",
            urlPropia: canal.urlPropia,
            llave: "live:\(canal.id)",
            cartel: canal.logo
        )
    }

    func abrir(titulo: Titulo) async {
        if titulo.clase == .serie { return }
        await abrirPedido(
            titulo: titulo.nombre,
            claseAPI: "movie",
            claseLocal: titulo.clase,
            id: titulo.id,
            ext: titulo.extensionContenedor,
            urlPropia: titulo.urlPropia,
            llave: "\(titulo.clase.rawValue):\(titulo.id)",
            cartel: titulo.cartel
        )
    }

    func abrir(episodio: Episodio, serie: Titulo) async {
        await abrirPedido(
            titulo: episodio.nombre.isEmpty ? serie.nombre : episodio.nombre,
            claseAPI: "series",
            claseLocal: .episodio,
            id: episodio.id,
            ext: episodio.extensionContenedor,
            urlPropia: episodio.urlPropia,
            llave: "episodio:\(episodio.id)",
            cartel: episodio.cartel.isEmpty ? serie.cartel : episodio.cartel,
            serieId: serie.id,
            temporada: episodio.temporada,
            numero: episodio.numero
        )
    }

    private func abrirPedido(
        titulo: String,
        claseAPI: String,
        claseLocal: ClaseMedio,
        id: String,
        ext: String,
        urlPropia: String,
        llave: String,
        cartel: String,
        serieId: String = "",
        temporada: Int = 0,
        numero: Int = 0
    ) async {
        if VistaPrevia.activa {
            reproduciendo = PedidoReproduccion(
                titulo: titulo,
                url: URL(string: "https://example.invalid/vista-previa")!,
                galleta: nil,
                vale: nil,
                visto: Visto(
                    llave: llave, titulo: titulo, cartel: cartel,
                    clase: claseLocal == .directo ? "live" : "vod",
                    idStream: id, extensionContenedor: ext, serieId: serieId,
                    temporada: temporada, episodio: numero, segundo: 0, duracion: 0
                ),
                esDirecto: claseLocal == .directo
            )
            return
        }
        do {
            let resuelto = try await resolverURL(claseAPI: claseAPI, id: id, ext: ext, urlPropia: urlPropia)
            // La galleta solo hace falta si el vídeo pasa por totalplayer.app.
            // Pedirla siempre no es el fallo: el fallo era mandarla también
            // al servidor de la lista.
            let galleta = origen == .gestionada ? await ClienteCasa.compartido.galletaParaVideo() : nil
            reproduciendo = PedidoReproduccion(
                titulo: titulo,
                url: resuelto.url,
                galleta: galleta,
                vale: resuelto.vale,
                visto: Visto(
                    llave: llave,
                    titulo: titulo,
                    cartel: cartel,
                    clase: claseLocal == .directo ? "live" : (claseLocal == .episodio ? "serie" : "vod"),
                    idStream: id,
                    extensionContenedor: ext,
                    serieId: serieId,
                    temporada: temporada,
                    episodio: numero,
                    segundo: 0,
                    duracion: 0
                ),
                esDirecto: claseLocal == .directo
            )
        } catch {
            aviso = error.localizedDescription
        }
    }

    private func resolverURL(claseAPI: String, id: String, ext: String, urlPropia: String) async throws -> EnlaceVideo {
        if !urlPropia.isEmpty {
            // El vale no se pide aquí: un MP4 o un HLS compatible no puede
            // esperar a totalplayer.app para empezar.
            return EnlaceVideo(url: try urlReproducible(urlPropia), vale: nil)
        }
        if origen == .gestionada {
            return try await ClienteCasa.compartido.enlaceParaVer(clase: claseAPI, id: id, ext: ext)
        }
        guard let creds = leerCredenciales() else { throw FalloApp.mensaje("Falta la lista") }
        let url: URL?
        switch claseAPI {
        case "movie":
            url = ClienteXtream.urlPelicula(servidor: creds.servidor, usuario: creds.usuario, clave: creds.clave, id: id, ext: ext)
        case "series":
            url = ClienteXtream.urlEpisodio(servidor: creds.servidor, usuario: creds.usuario, clave: creds.clave, id: id, ext: ext)
        default:
            url = ClienteXtream.urlDirecto(servidor: creds.servidor, usuario: creds.usuario, clave: creds.clave, id: id)
        }
        guard let url else { throw FalloApp.mensaje("No se ha podido armar el enlace") }
        return EnlaceVideo(url: url, vale: nil)
    }

    /// VLC abre el TS tal cual. Cambiarlo a `.m3u8` fallaba en los paneles
    /// que solo sirven TS, y el directo no llegaba a arrancar.
    private func urlReproducible(_ crudo: String) throws -> URL {
        let texto = crudo.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let url = URL(string: texto) else { throw FalloApp.mensaje("El enlace de vídeo no es válido") }
        return url
    }

    private func descargarM3U() async throws -> String {
        guard let creds = leerCredenciales(), let url = URL(string: creds.urlM3U) else {
            throw FalloApp.mensaje("Falta el enlace de la lista")
        }
        var peticion = URLRequest(url: url)
        peticion.timeoutInterval = 120
        // Muchos paneles IPTV solo contestan si el cliente se presenta como VLC
        peticion.setValue("VLC/3.0.20 LibVLC/3.0.20", forHTTPHeaderField: "User-Agent")
        peticion.setValue("audio/x-mpegurl, application/vnd.apple.mpegurl, */*", forHTTPHeaderField: "Accept")
        let (datos, respuesta) = try await URLSession.shared.data(for: peticion)
        let codigo = (respuesta as? HTTPURLResponse)?.statusCode ?? 0
        guard (200..<300).contains(codigo) else { throw FalloApp.mensaje("La lista respondió \(codigo)") }
        if let texto = String(data: datos, encoding: .utf8), !texto.isEmpty { return texto }
        if let texto = String(data: datos, encoding: .isoLatin1), !texto.isEmpty { return texto }
        if let texto = String(data: datos, encoding: .windowsCP1252), !texto.isEmpty { return texto }
        throw FalloApp.mensaje("La lista no se ha podido leer")
    }

    private func guardarCredenciales(_ creds: CredencialesPropias) {
        if let datos = try? JSONEncoder().encode(creds), let texto = String(data: datos, encoding: .utf8) {
            Llavero.guardar(texto, cuenta: "credenciales")
        }
    }

    func leerCredenciales() -> CredencialesPropias? {
        guard let texto = Llavero.leer("credenciales"), let datos = texto.data(using: .utf8) else { return nil }
        return try? JSONDecoder().decode(CredencialesPropias.self, from: datos)
    }
}

struct PedidoReproduccion: Identifiable {
    var id: String { visto.llave }
    var titulo: String
    var url: URL
    var galleta: String?
    /// Vale del servidor para el conversor. Vacío si no se pudo pedir.
    var vale: String? = nil
    var visto: Visto
    var esDirecto: Bool = false
}

struct EnlaceVideo {
    var url: URL
    var vale: String?
}
