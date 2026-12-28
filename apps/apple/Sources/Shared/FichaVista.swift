import SwiftUI
import UIKit

struct FichaPeliculaVista: View {
    @EnvironmentObject private var sesion: SesionApp
    let titulo: Titulo
    @State private var ficha: Titulo?
    @State private var gente: [ActorReparto] = []
    @State private var desplazamiento: CGFloat = 0

    private var actual: Titulo { ficha ?? sesion.mejorado(titulo) }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Color.clear.frame(height: 1)
                    .background(ObservadorDesplazamientoFicha(valor: $desplazamiento))
                CabeceraFicha(titulo: actual)
                VStack(alignment: .leading, spacing: 12) {
                    Text(actual.nombre).font(.largeTitle.weight(.bold))
                    // Año, nota y género iban en una línea y otra vez en
                    // pastillas. Con una sola fila se lee igual y no se pisa.
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            if !actual.nota.isEmpty { pastilla("★ \(actual.nota.replacingOccurrences(of: ".", with: ","))") }
                            if !actual.anio.isEmpty { pastilla(actual.anio) }
                            if !actual.duracion.isEmpty { pastilla(actual.duracion) }
                            if !actual.generos.isEmpty { pastilla(actual.generos) }
                        }
                    }
                    if !actual.sinopsis.isEmpty {
                        Text(actual.sinopsis).foregroundStyle(Tema.textoDim)
                    } else {
                        Text(String(localized: "ficha.sinSinopsis")).foregroundStyle(Tema.textoDim)
                    }
                    HStack(spacing: 12) {
                        Button {
                            Task { await sesion.abrir(titulo: actual) }
                        } label: {
                            Label(String(localized: "ficha.reproducir"), systemImage: "play.fill")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(BotonMarca())
                        Button {
                            sesion.alternarFavorito("pelicula:\(titulo.id)")
                        } label: {
                            Image(systemName: sesion.favoritos.contains("pelicula:\(titulo.id)") ? "heart.fill" : "heart")
                                .frame(width: 52, height: 52)
                                .background(Tema.elevado2)
                                .clipShape(Circle())
                        }
                        .accessibilityLabel(String(localized: "catalogo.favorito"))
                    }
                    BloqueReparto(gente: gente, delPanel: actual.reparto)
                    if !actual.director.isEmpty {
                        credito(String(localized: "ficha.direccion"), actual.director)
                    }
                }
                .padding(.horizontal, 20)
                similares
                CreditoTmdb(visible: sesion.hayTmdb || !actual.fondo.isEmpty || !gente.isEmpty)
                // El último bloque no puede quedar pegado al indicador de
                // inicio: sin este hueco el crédito de TMDB se corta.
                Color.clear.frame(height: 110)
            }
        }
        .fondoApp()
        .proteccionFicha(desplazamiento: desplazamiento)
        .task {
            ficha = await sesion.ficha(de: titulo)
            gente = await sesion.reparto(de: ficha ?? titulo)
        }
        .onAppear { sesion.entrarEnFicha() }
        .onDisappear { sesion.salirDeFicha() }
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
    }

    @ViewBuilder
    private var similares: some View {
        let otras = PortadaCatalogo.similares(a: titulo, en: sesion.peliculas).map { sesion.mejorado($0) }
        if !otras.isEmpty {
            FilaHorizontal(titulo: String(localized: "ficha.similares"), items: otras) { otra in
                NavigationLink {
                    FichaPeliculaVista(titulo: otra)
                } label: {
                    TarjetaTitulo(titulo: otra).frame(width: 118)
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func pastilla(_ texto: String) -> some View {
        Text(texto)
            .font(.caption.weight(.semibold))
            .lineLimit(1)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(Tema.elevado2)
            .clipShape(Capsule())
    }

    private func credito(_ etiqueta: String, _ valor: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(etiqueta).font(.caption.weight(.semibold)).foregroundStyle(Tema.carmesiVivo)
            Text(valor).foregroundStyle(Tema.textoDim)
        }
    }
}

struct FichaSerieVista: View {
    @EnvironmentObject private var sesion: SesionApp
    let serie: Titulo
    @State private var episodios: [Episodio] = []
    @State private var temporada = 1
    @State private var cargando = true
    @State private var ficha: Titulo?
    @State private var gente: [ActorReparto] = []
    @State private var desplazamiento: CGFloat = 0

    private var actual: Titulo { ficha ?? sesion.mejorado(serie) }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Color.clear.frame(height: 1)
                    .background(ObservadorDesplazamientoFicha(valor: $desplazamiento))
                CabeceraFicha(titulo: actual, simbolo: "play.rectangle.on.rectangle")
                VStack(alignment: .leading, spacing: 12) {
                    Text(actual.nombre).font(.largeTitle.weight(.bold))
                    // En una sola fila «2 temporadas» se cortaba en el borde
                    // derecho. Si no caben, las pastillas bajan enteras.
                    FlujoPastillas(espacio: 8) {
                        if !actual.nota.isEmpty { pastillaSerie("★ \(actual.nota.replacingOccurrences(of: ".", with: ","))") }
                        if !actual.anio.isEmpty { pastillaSerie(actual.anio) }
                        if !actual.duracion.isEmpty { pastillaSerie(actual.duracion) }
                        if !actual.generos.isEmpty { pastillaSerie(actual.generos) }
                        pastillaSerie(subtitulo)
                    }
                    if !actual.sinopsis.isEmpty {
                        Text(actual.sinopsis).foregroundStyle(Tema.textoDim)
                    } else {
                        Text(String(localized: "ficha.sinSinopsis")).foregroundStyle(Tema.textoDim)
                    }
                    HStack(spacing: 12) {
                        Button {
                            if let primero = episodios.first {
                                Task { await sesion.abrir(episodio: primero, serie: serie) }
                            }
                        } label: {
                            Label(String(localized: "ficha.verPrimero"), systemImage: "play.fill")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(BotonMarca())
                        .disabled(episodios.isEmpty)
                        Button {
                            sesion.alternarFavorito("serie:\(serie.id)")
                        } label: {
                            Image(systemName: sesion.favoritos.contains("serie:\(serie.id)") ? "heart.fill" : "heart")
                                .frame(width: 52, height: 52)
                                .background(Tema.elevado2)
                                .clipShape(Circle())
                        }
                    }
                    BloqueReparto(gente: gente, delPanel: actual.reparto)
                    if !actual.director.isEmpty {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(String(localized: "ficha.direccion")).font(.caption.weight(.semibold)).foregroundStyle(Tema.carmesiVivo)
                            Text(actual.director).foregroundStyle(Tema.textoDim)
                        }
                    }

                    if cargando {
                        ProgressView().tint(Tema.carmesi)
                    } else if episodios.isEmpty {
                        EstadoVacio(icono: "play.rectangle", titulo: String(localized: "series.sinEpisodios"), texto: String(localized: "catalogo.vacioTexto"))
                    } else {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack {
                                ForEach(temporadas, id: \.self) { cual in
                                    ChipCategoria(titulo: "T\(cual)", activo: temporada == cual) { temporada = cual }
                                }
                            }
                        }
                        ForEach(episodios.filter { $0.temporada == temporada }) { episodio in
                            Button {
                                Task { await sesion.abrir(episodio: episodio, serie: serie) }
                            } label: {
                                HStack(alignment: .top, spacing: 12) {
                                    ArteRemoto(url: episodio.cartel.isEmpty ? actual.cartel : episodio.cartel, titulo: "E\(episodio.numero)", muestraLeyenda: false)
                                        .frame(width: 112, height: 64)
                                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(episodio.nombre.isEmpty ? "E\(episodio.numero)" : episodio.nombre)
                                            .font(.headline)
                                            .foregroundStyle(Tema.texto)
                                        HStack(spacing: 8) {
                                            Text("T\(episodio.temporada) · E\(episodio.numero)")
                                            if !episodio.duracion.isEmpty { Text(episodio.duracion) }
                                        }
                                        .font(.caption)
                                        .foregroundStyle(Tema.textoDim)
                                        if !episodio.sinopsis.isEmpty {
                                            Text(episodio.sinopsis)
                                                .font(.caption)
                                                .foregroundStyle(Tema.textoDim)
                                                .lineLimit(2)
                                        }
                                    }
                                    Spacer()
                                    Image(systemName: "play.circle.fill")
                                        .font(.title2)
                                        .foregroundStyle(Tema.carmesiVivo)
                                }
                                .padding(10)
                                .background(Tema.elevado)
                                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding(.horizontal, 20)
                similaresSerie
                CreditoTmdb(visible: sesion.hayTmdb || !actual.fondo.isEmpty || !gente.isEmpty)
                // Mismo hueco que en cine: el crédito y el último episodio
                // tienen que poder leerse enteros al final del scroll.
                Color.clear.frame(height: 110)
            }
        }
        .fondoApp()
        .proteccionFicha(desplazamiento: desplazamiento)
        .task {
            cargando = true
            ficha = await sesion.ficha(de: serie)
            gente = await sesion.reparto(de: ficha ?? serie)
            episodios = await sesion.episodios(de: serie)
            // La primera temporada, no la primera que llegue. En la vista
            // previa Casa del agua solo tenía S02 y la ficha abría en «T2».
            temporada = episodios.map(\.temporada).min() ?? 1
            cargando = false
        }
        .onAppear { sesion.entrarEnFicha() }
        .onDisappear { sesion.salirDeFicha() }
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
    }

    @ViewBuilder
    private var similaresSerie: some View {
        let otras = PortadaCatalogo.similares(a: serie, en: sesion.series).map { sesion.mejorado($0) }
        if !otras.isEmpty {
            FilaHorizontal(titulo: String(localized: "ficha.similares"), items: otras) { otra in
                NavigationLink {
                    FichaSerieVista(serie: otra)
                } label: {
                    TarjetaTitulo(titulo: otra).frame(width: 118)
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var temporadas: [Int] {
        Array(Set(episodios.map(\.temporada))).sorted()
    }

    private var subtitulo: String {
        let n = Set(episodios.map(\.temporada)).count
        if n == 0 { return String(localized: "pestana.series") }
        return n == 1 ? String(localized: "ficha.unaTemporada") : String(format: String(localized: "ficha.variasTemporadas"), n)
    }

    private func pastillaSerie(_ texto: String) -> some View {
        Text(texto)
            .font(.caption.weight(.semibold))
            .lineLimit(1)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(Tema.elevado2)
            .clipShape(Capsule())
    }
}

/// Banner de ficha: fondo apaisado de TMDB si lo hay; si no, la carátula
/// del panel, que es lo que se enseñaba hasta ahora.
struct CabeceraFicha: View {
    let titulo: Titulo
    var simbolo: String = "film"

    var body: some View {
        ZStack(alignment: .bottomLeading) {
            ArteRemoto(
                url: titulo.fondo.isEmpty ? titulo.cartel : titulo.fondo,
                titulo: titulo.nombre,
                simbolo: simbolo,
                muestraLeyenda: false
            )
            // Más alto que antes: la imagen sube hasta el borde, debajo de
            // la hora, en vez de empezar bajo una franja negra.
            .frame(height: titulo.fondo.isEmpty ? 340 : 380)
            .frame(maxWidth: .infinity)
            .clipped()
            LinearGradient(colors: [.clear, Tema.fondo], startPoint: .center, endPoint: .bottom)
            if !titulo.fondo.isEmpty, !titulo.cartel.isEmpty {
                ArteRemoto(url: titulo.cartel, titulo: titulo.nombre, simbolo: simbolo)
                    .frame(width: 108, height: 162)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .stroke(Tema.borde, lineWidth: 1)
                    )
                    .padding(20)
            }
        }
    }
}

struct BloqueReparto: View {
    let gente: [ActorReparto]
    let delPanel: String

    var body: some View {
        if !gente.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                Text(String(localized: "ficha.reparto"))
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Tema.carmesiVivo)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(alignment: .top, spacing: 12) {
                        ForEach(gente) { actor in
                            VStack(spacing: 6) {
                                CaraActor(actor: actor)
                                Text(actor.nombre)
                                    .font(.caption.weight(.semibold))
                                    .lineLimit(2)
                                    .multilineTextAlignment(.center)
                                if !actor.personaje.isEmpty {
                                    Text(actor.personaje)
                                        .font(.caption2)
                                        .foregroundStyle(Tema.textoDim)
                                        .lineLimit(2)
                                        .multilineTextAlignment(.center)
                                }
                            }
                            .frame(width: 76)
                        }
                    }
                }
            }
        } else if !delPanel.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            VStack(alignment: .leading, spacing: 4) {
                Text(String(localized: "ficha.reparto"))
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Tema.carmesiVivo)
                Text(delPanel.replacingOccurrences(of: ",", with: "  ·  "))
                    .foregroundStyle(Tema.textoDim)
            }
        }
    }
}

struct CaraActor: View {
    let actor: ActorReparto

    var body: some View {
        ZStack {
            Circle().fill(Tema.elevado2)
            if let local = ImagenLocal.cargar(actor.foto) {
                Image(uiImage: local).resizable().scaledToFill()
                    .frame(width: 64, height: 64)
                    .clipped()
            } else if let url = URL(string: actor.foto), !actor.foto.isEmpty {
                AsyncImage(url: url) { fase in
                    switch fase {
                    case .success(let imagen):
                        imagen.resizable().scaledToFill()
                    default:
                        iniciales
                    }
                }
            } else {
                iniciales
            }
        }
        .frame(width: 64, height: 64)
        .clipShape(Circle())
    }

    private var iniciales: some View {
        Text(inicialesTexto)
            .font(.caption.weight(.bold))
            .foregroundStyle(Tema.textoDim)
    }

    private var inicialesTexto: String {
        actor.nombre.split(separator: " ").prefix(2).compactMap { $0.first }.map(String.init).joined().uppercased()
    }
}

/// La ficha sube la imagen hasta arriba, como Netflix. En reposo basta un
/// degradado para leer la hora. Al desplazar, la franja se vuelve opaca:
/// si no, las pastillas y el reparto se leen encima del reloj.
private struct ProteccionFicha: ViewModifier {
    var desplazamiento: CGFloat

    /// `desplazamiento` es el `contentOffset.y` del scroll: 0 en reposo.
    /// A los 20 puntos la franja ya tapa hora y botón de volver; si no,
    /// el título de la serie se leía encima del reloj.
    private var desplazada: Bool { desplazamiento > 20 }

    private var velo: Double { desplazada ? 1 : 0.38 }

    func body(content: Content) -> some View {
        content
            .ignoresSafeArea(edges: .top)
            .overlay(alignment: .top) {
                VStack(spacing: 0) {
                    Tema.fondo.opacity(velo)
                        .frame(height: 124)
                    LinearGradient(
                        colors: [Tema.fondo.opacity(velo), .clear],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                    .frame(height: 32)
                }
                .ignoresSafeArea(edges: .top)
                .allowsHitTesting(false)
            }
            #if os(iOS)
            .toolbarBackground(.hidden, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
            #endif
    }
}

/// SwiftUI no avisaba del scroll de la ficha de serie: había varios
/// `ScrollView` anidados y la preferencia volvía a 0 al salir el
/// sentinel. Se lee el `UIScrollView` vertical que envuelve la ficha.
private struct ObservadorDesplazamientoFicha: UIViewRepresentable {
    @Binding var valor: CGFloat

    func makeUIView(context: Context) -> VistaObservadora {
        let vista = VistaObservadora()
        vista.alCambiar = { valor = $0 }
        return vista
    }

    func updateUIView(_ uiView: VistaObservadora, context: Context) {
        uiView.alCambiar = { valor = $0 }
        uiView.enganchar()
    }

    final class VistaObservadora: UIView {
        var alCambiar: ((CGFloat) -> Void)?
        private var observacion: NSKeyValueObservation?

        override func didMoveToWindow() {
            super.didMoveToWindow()
            enganchar()
        }

        override func layoutSubviews() {
            super.layoutSubviews()
            enganchar()
        }

        func enganchar() {
            guard observacion == nil, let scroll = scrollVertical() else { return }
            observacion = scroll.observe(\.contentOffset, options: [.initial, .new]) { [weak self] visto, _ in
                let y = visto.contentOffset.y + visto.adjustedContentInset.top
                DispatchQueue.main.async { self?.alCambiar?(y) }
            }
        }

        /// El primer `UIScrollView` al subir es el de la ficha. Los
        /// horizontales de chips y similares no son ancestros de este
        /// sentinel.
        private func scrollVertical() -> UIScrollView? {
            var actual: UIView? = superview
            while let vista = actual {
                if let scroll = vista as? UIScrollView { return scroll }
                actual = vista.superview
            }
            return nil
        }
    }
}

private extension View {
    func proteccionFicha(desplazamiento: CGFloat) -> some View {
        modifier(ProteccionFicha(desplazamiento: desplazamiento))
    }
}

struct CreditoTmdb: View {
    var visible: Bool

    var body: some View {
        if visible {
            Text(String(localized: "ficha.tmdb"))
                .font(.caption2)
                .foregroundStyle(Tema.textoDim)
                .padding(.horizontal, 20)
        }
    }
}
