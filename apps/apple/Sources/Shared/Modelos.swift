import Foundation

/// De dónde sale la lista que se está viendo.
enum OrigenLista: String, Codable, Sendable {
    /// El cliente entró con el usuario de su proveedor. La línea se queda
    /// en totalplayer.app: este aparato no la ve ni la guarda.
    case gestionada
    /// Xtream que el usuario ha escrito él. Es suyo y ya lo conoce.
    case xtreamPropio
    /// Un enlace M3U que el usuario ha pegado.
    case m3uPropio
}

enum ClaseMedio: String, Codable, Sendable {
    case directo
    case pelicula
    case serie
    case episodio
}

struct Categoria: Identifiable, Hashable, Sendable {
    var id: String
    var nombre: String
}

struct Canal: Identifiable, Hashable, Sendable {
    var id: String
    var nombre: String
    var logo: String
    var categoriaId: String
    var epgId: String
    /// Solo en listas propias. En las gestionadas se pide al reproducir.
    var urlPropia: String
}

struct Titulo: Identifiable, Hashable, Sendable {
    var id: String
    var nombre: String
    var cartel: String
    var categoriaId: String
    var extensionContenedor: String
    var clase: ClaseMedio
}

struct Episodio: Identifiable, Hashable, Sendable {
    var id: String
    var nombre: String
    var temporada: Int
    var numero: Int
    var extensionContenedor: String
}

struct ProgramaGuia: Identifiable, Hashable, Sendable {
    var id: String
    var titulo: String
    var inicio: String
    var fin: String
}

struct Visto: Codable, Hashable, Sendable {
    var llave: String
    var titulo: String
    var cartel: String
    var clase: String
    var idStream: String
    var extensionContenedor: String
    var serieId: String
    var temporada: Int
    var episodio: Int
    var segundo: Double
    var duracion: Double
}

struct CredencialesPropias: Codable, Sendable {
    var servidor: String
    var usuario: String
    var clave: String
    var urlM3U: String
}

enum FalloApp: LocalizedError, Sendable {
    case mensaje(String)
    var errorDescription: String? {
        switch self {
        case .mensaje(let texto): return texto
        }
    }
}
