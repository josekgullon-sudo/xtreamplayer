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
    @Published var aviso = ""
    @Published var reproduciendo: PedidoReproduccion?

    private let claveFavoritos = "favoritos.v1"
    private let claveOrigen = "origen.v1"

    init() {
        favoritos = Set(UserDefaults.standard.stringArray(forKey: claveFavoritos) ?? [])
        if let crudo = UserDefaults.standard.string(forKey: claveOrigen) {
            origen = OrigenLista(rawValue: crudo)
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
        defer { cargando = false }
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
        let creds = CredencialesPropias(servidor: "", usuario: "", clave: "", urlM3U: url)
        guardarCredenciales(creds)
        origen = .m3uPropio
        UserDefaults.standard.set(OrigenLista.m3uPropio.rawValue, forKey: claveOrigen)
        await cargarCatalogo(tipoGestionado: "m3u")
    }

    func reanudarSiHaySesion() async {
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
        vistos = []
        UserDefaults.standard.removeObject(forKey: claveOrigen)
    }

    func alternarFavorito(_ llave: String) {
        if favoritos.contains(llave) { favoritos.remove(llave) } else { favoritos.insert(llave) }
        UserDefaults.standard.set(Array(favoritos), forKey: claveFavoritos)
    }

    func cargarCatalogo(tipoGestionado: String) async {
        cargando = true
        aviso = ""
        defer { cargando = false }
        do {
            if origen == .m3uPropio || (origen == .gestionada && tipoGestionado == "m3u") {
                let texto: String
                if origen == .gestionada {
                    texto = try await ClienteCasa.compartido.listaM3U()
                } else {
                    texto = try await descargarM3U()
                }
                canales = AnalizadorM3U.analizar(texto)
                categoriasDirecto = AnalizadorM3U.categorias(de: canales)
                peliculas = []
                series = []
            } else if origen == .gestionada {
                async let cats = ClienteCasa.compartido.catalogoXtream(accion: "get_live_categories")
                async let vivos = ClienteCasa.compartido.catalogoXtream(accion: "get_live_streams")
                async let catsCine = ClienteCasa.compartido.catalogoXtream(accion: "get_vod_categories")
                async let cine = ClienteCasa.compartido.catalogoXtream(accion: "get_vod_streams")
                async let catsSerie = ClienteCasa.compartido.catalogoXtream(accion: "get_series_categories")
                async let listaSeries = ClienteCasa.compartido.catalogoXtream(accion: "get_series")
                categoriasDirecto = LecturaCatalogo.categorias(try await cats)
                canales = LecturaCatalogo.canales(try await vivos)
                categoriasCine = LecturaCatalogo.categorias(try await catsCine)
                peliculas = LecturaCatalogo.titulos(try await cine, clase: .pelicula)
                categoriasSeries = LecturaCatalogo.categorias(try await catsSerie)
                series = LecturaCatalogo.titulos(try await listaSeries, clase: .serie)
                vistos = (try? await ClienteCasa.compartido.leerVistos()) ?? []
            } else if let creds = leerCredenciales() {
                let cats = try await ClienteXtream.pedir(servidor: creds.servidor, usuario: creds.usuario, clave: creds.clave, accion: "get_live_categories")
                let vivos = try await ClienteXtream.pedir(servidor: creds.servidor, usuario: creds.usuario, clave: creds.clave, accion: "get_live_streams")
                let catsCine = try await ClienteXtream.pedir(servidor: creds.servidor, usuario: creds.usuario, clave: creds.clave, accion: "get_vod_categories")
                let cine = try await ClienteXtream.pedir(servidor: creds.servidor, usuario: creds.usuario, clave: creds.clave, accion: "get_vod_streams")
                let catsSerie = try await ClienteXtream.pedir(servidor: creds.servidor, usuario: creds.usuario, clave: creds.clave, accion: "get_series_categories")
                let listaSeries = try await ClienteXtream.pedir(servidor: creds.servidor, usuario: creds.usuario, clave: creds.clave, accion: "get_series")
                categoriasDirecto = LecturaCatalogo.categorias(cats)
                canales = LecturaCatalogo.canales(vivos)
                categoriasCine = LecturaCatalogo.categorias(catsCine)
                peliculas = LecturaCatalogo.titulos(cine, clase: .pelicula)
                categoriasSeries = LecturaCatalogo.categorias(catsSerie)
                series = LecturaCatalogo.titulos(listaSeries, clase: .serie)
            }
        } catch {
            aviso = error.localizedDescription
        }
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

    func episodios(de serie: Titulo) async -> [Episodio] {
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
        let claseAPI = titulo.clase == .serie ? "series" : "movie"
        await abrirPedido(
            titulo: titulo.nombre,
            claseAPI: claseAPI,
            claseLocal: titulo.clase,
            id: titulo.id,
            ext: titulo.extensionContenedor,
            urlPropia: "",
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
            urlPropia: "",
            llave: "episodio:\(episodio.id)",
            cartel: serie.cartel,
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
        do {
            let url = try await resolverURL(claseAPI: claseAPI, id: id, ext: ext, urlPropia: urlPropia)
            let galleta = origen == .gestionada ? await ClienteCasa.compartido.galletaParaVideo() : nil
            reproduciendo = PedidoReproduccion(
                titulo: titulo,
                url: url,
                galleta: galleta,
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
                )
            )
        } catch {
            aviso = error.localizedDescription
        }
    }

    private func resolverURL(claseAPI: String, id: String, ext: String, urlPropia: String) async throws -> URL {
        if !urlPropia.isEmpty, let url = URL(string: urlPropia) { return url }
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
        return url
    }

    private func descargarM3U() async throws -> String {
        guard let creds = leerCredenciales(), let url = URL(string: creds.urlM3U) else {
            throw FalloApp.mensaje("Falta el enlace de la lista")
        }
        let (datos, respuesta) = try await URLSession.shared.data(from: url)
        let codigo = (respuesta as? HTTPURLResponse)?.statusCode ?? 0
        guard (200..<300).contains(codigo) else { throw FalloApp.mensaje("La lista respondió \(codigo)") }
        return String(data: datos, encoding: .utf8) ?? ""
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
    var visto: Visto
}
