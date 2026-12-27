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
    var cuantos: Int = 0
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
    var sinopsis: String = ""
    var anio: String = ""
    var nota: String = ""
    var urlPropia: String = ""
    /// Cuándo lo añadió el panel, en segundos. 0 si la lista no lo dice.
    var alta: Double = 0
    var generos: String = ""
    /// Fondo apaisado de TMDB. Vacío si no hay: el panel no lo manda.
    var fondo: String = ""
    /// Cuánta gente ha votado la nota de TMDB. 0 si no hay.
    var votos: Int = 0
    /// Nombres que manda el panel, separados por comas. Las caras salen de TMDB.
    var reparto: String = ""
    var duracion: String = ""
    var director: String = ""
}

/// Lo que `/api/meta` añade a un título. Misma forma que `lib/portada.ts`.
struct MetaTitulo: Hashable, Sendable {
    var llave: String
    var fondo: String
    var cartel: String
    var sinopsis: String
    var nota: Double
    var votos: Int
    var generos: String
    var anio: String
}

/// Un actor con cara, tal y como lo devuelve `/api/reparto`.
struct ActorReparto: Identifiable, Hashable, Sendable {
    var id: String { "\(nombre)|\(personaje)" }
    var nombre: String
    var personaje: String
    var foto: String
}

struct Episodio: Identifiable, Hashable, Sendable {
    var id: String
    var nombre: String
    var temporada: Int
    var numero: Int
    var extensionContenedor: String
    var urlPropia: String = ""
    var cartel: String = ""
    var sinopsis: String = ""
    var duracion: String = ""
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

struct EntradaM3U: Hashable, Sendable {
    var nombre: String
    var logo: String
    var grupo: String
    var epg: String
    var url: String
}

enum FalloApp: LocalizedError, Sendable {
    case mensaje(String)
    var errorDescription: String? {
        switch self {
        case .mensaje(let texto): return texto
        }
    }
}

/// Un get.php con usuario y contraseña es un panel Xtream. Tratarlo como
/// M3U deja el cine y las series fuera, que es lo que le pasó a la primera
/// TestFlight: la web extrae las credenciales y pide la API.
enum EnlaceLista {
    static func credencialesXtream(desde url: String) -> CredencialesPropias? {
        let limpia = url.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let partes = URLComponents(string: limpia) else { return nil }
        let usuario = partes.queryItems?.first(where: { $0.name.lowercased() == "username" })?.value ?? ""
        let clave = partes.queryItems?.first(where: { $0.name.lowercased() == "password" })?.value ?? ""
        guard !usuario.isEmpty, !clave.isEmpty else { return nil }
        let esquema = partes.scheme ?? "http"
        guard let host = partes.host, !host.isEmpty else { return nil }
        let puerto = partes.port.map { ":\($0)" } ?? ""
        return CredencialesPropias(
            servidor: "\(esquema)://\(host)\(puerto)",
            usuario: usuario,
            clave: clave,
            urlM3U: limpia
        )
    }

    static func pareceGetPhp(_ url: String) -> Bool {
        url.lowercased().contains("get.php")
    }
}
