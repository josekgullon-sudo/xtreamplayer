import SwiftUI

struct FichaPeliculaVista: View {
    @EnvironmentObject private var sesion: SesionApp
    let titulo: Titulo
    @State private var ficha: Titulo?

    private var actual: Titulo { ficha ?? titulo }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                ZStack(alignment: .bottomLeading) {
                    ArteRemoto(url: actual.cartel, titulo: actual.nombre)
                        .frame(height: 280)
                        .frame(maxWidth: .infinity)
                        .clipped()
                    LinearGradient(colors: [.clear, Tema.fondo], startPoint: .center, endPoint: .bottom)
                }
                VStack(alignment: .leading, spacing: 12) {
                    Text(actual.nombre).font(.largeTitle.weight(.bold))
                    HStack(spacing: 8) {
                        if !actual.nota.isEmpty { pastilla("★ \(actual.nota)") }
                        if !actual.anio.isEmpty { pastilla(actual.anio) }
                        if !actual.generos.isEmpty { pastilla(actual.generos) }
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
                }
                .padding(.horizontal, 20)
                similares
                    .padding(.bottom, 40)
            }
        }
        .fondoApp()
        .task { ficha = await sesion.ficha(de: titulo) }
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
    }

    @ViewBuilder
    private var similares: some View {
        let otras = PortadaCatalogo.similares(a: titulo, en: sesion.peliculas)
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
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(Tema.elevado2)
            .clipShape(Capsule())
    }
}

struct FichaSerieVista: View {
    @EnvironmentObject private var sesion: SesionApp
    let serie: Titulo
    @State private var episodios: [Episodio] = []
    @State private var temporada = 1
    @State private var cargando = true
    @State private var ficha: Titulo?

    private var actual: Titulo { ficha ?? serie }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                ArteRemoto(url: actual.cartel, titulo: actual.nombre, simbolo: "play.rectangle.on.rectangle")
                    .frame(height: 240)
                    .frame(maxWidth: .infinity)
                    .clipped()
                VStack(alignment: .leading, spacing: 12) {
                    Text(actual.nombre).font(.largeTitle.weight(.bold))
                    HStack(spacing: 8) {
                        if !actual.nota.isEmpty { pastillaSerie("★ \(actual.nota)") }
                        if !actual.anio.isEmpty { pastillaSerie(actual.anio) }
                        pastillaSerie(subtitulo)
                    }
                    if !actual.sinopsis.isEmpty {
                        Text(actual.sinopsis).foregroundStyle(Tema.textoDim)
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
                                HStack(spacing: 12) {
                                    ArteRemoto(url: episodio.cartel.isEmpty ? serie.cartel : episodio.cartel, titulo: "E\(episodio.numero)")
                                        .frame(width: 96, height: 58)
                                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(episodio.nombre.isEmpty ? "E\(episodio.numero)" : episodio.nombre)
                                            .font(.headline)
                                            .foregroundStyle(Tema.texto)
                                        Text("T\(episodio.temporada) · E\(episodio.numero)")
                                            .font(.caption)
                                            .foregroundStyle(Tema.textoDim)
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
                Color.clear.frame(height: 24)
            }
        }
        .fondoApp()
        .task {
            cargando = true
            ficha = await sesion.ficha(de: serie)
            episodios = await sesion.episodios(de: serie)
            temporada = episodios.first?.temporada ?? 1
            cargando = false
        }
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
    }

    @ViewBuilder
    private var similaresSerie: some View {
        let otras = PortadaCatalogo.similares(a: serie, en: sesion.series)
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
        if n == 0 { return serie.categoriaId }
        return n == 1 ? "1 temporada" : "\(n) temporadas"
    }

    private func pastillaSerie(_ texto: String) -> some View {
        Text(texto)
            .font(.caption.weight(.semibold))
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(Tema.elevado2)
            .clipShape(Capsule())
    }
}
