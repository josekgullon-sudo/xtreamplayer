import SwiftUI

/// Los mismos tokens que la web rediseñada: fondo casi negro, superficies
/// un escalón más claras y el rojo de marca solo donde hay que pulsar.
enum Tema {
    static let fondo = Color(red: 0.055, green: 0.055, blue: 0.063)
    static let elevado = Color(red: 0.090, green: 0.090, blue: 0.102)
    static let elevado2 = Color(red: 0.125, green: 0.125, blue: 0.141)
    static let borde = Color(red: 0.180, green: 0.180, blue: 0.208)
    static let texto = Color(red: 0.957, green: 0.957, blue: 0.961)
    static let textoDim = Color(red: 0.631, green: 0.631, blue: 0.667)
    static let carmesi = Color(red: 0.898, green: 0.098, blue: 0.169)
    static let carmesiVivo = Color(red: 0.961, green: 0.145, blue: 0.227)

    static func iconoCategoria(_ nombre: String) -> String {
        let n = " \(nombre.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: Locale(identifier: "es")).lowercased()) "
        let familias: [(String, [String])] = [
            ("flag.checkered", ["f1", "formula", "moto", "motogp", "motor"]),
            ("figure.boxing", ["ufc", "boxeo", "mma", "lucha"]),
            ("soccerball", ["futbol", "laliga", "premier", "champions", "liga"]),
            ("sportscourt", ["deporte", "deportes", "sport", "dazn", "nba"]),
            ("calendar", ["evento", "eventos", "ppv"]),
            ("teddybear", ["infantil", "kids", "dibujos", "disney"]),
            ("music.note", ["musica", "music", "radio"]),
            ("newspaper", ["noticia", "noticias", "news"]),
            ("book", ["documental", "documentales", "historia"]),
            ("film", ["cine", "pelicula", "peliculas", "movie", "vod"]),
            ("play.rectangle.on.rectangle", ["serie", "series"]),
            ("antenna.radiowaves.left.and.right", ["tdt", "nacional"]),
        ]
        for (icono, palabras) in familias {
            if palabras.contains(where: { n.contains(" \($0) ") }) { return icono }
        }
        return "tv"
    }
}

struct MarcaTitulo: View {
    var tamano: Font = .largeTitle.weight(.bold)

    var body: some View {
        HStack(spacing: 0) {
            Text("TOTAL").foregroundStyle(Tema.texto)
            Text("player").foregroundStyle(Tema.carmesiVivo)
        }
        .font(tamano)
        .accessibilityLabel("TOTALplayer")
    }
}
