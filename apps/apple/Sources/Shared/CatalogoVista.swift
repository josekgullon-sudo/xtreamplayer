import SwiftUI

enum ModoCatalogo {
    case directo, cine, series
}

struct InicioVista: View {
    @EnvironmentObject private var sesion: SesionApp

    var body: some View {
        List {
            if !sesion.vistos.isEmpty {
                Section(String(localized: "inicio.seguir")) {
                    ForEach(sesion.vistos, id: \.llave) { visto in
                        Text(visto.titulo)
                    }
                }
            }
            Section(String(localized: "pestana.directo")) {
                ForEach(sesion.canales.prefix(8)) { canal in
                    Button(canal.nombre) { Task { await sesion.abrir(canal: canal) } }
                }
            }
            Section {
                NavigationLink(String(localized: "pestana.ajustes")) { AjustesVista() }
            }
        }
        .navigationTitle(sesion.marca.isEmpty ? "TOTALplayer" : sesion.marca)
    }
}

struct CatalogoVista: View {
    @EnvironmentObject private var sesion: SesionApp
    let modo: ModoCatalogo
    @State private var categoria = ""
    @State private var guia: [ProgramaGuia] = []
    @State private var canalGuia: Canal?

    var body: some View {
        #if os(iOS)
        NavigationSplitView {
            listaCategorias
        } detail: {
            NavigationStack { contenido }
        }
        .navigationTitle(titulo)
        #else
        NavigationStack {
            contenido
                .navigationTitle(titulo)
        }
        #endif
    }

    private var titulo: String {
        switch modo {
        case .directo: return String(localized: "pestana.directo")
        case .cine: return String(localized: "pestana.cine")
        case .series: return String(localized: "pestana.series")
        }
    }

    private var categorias: [Categoria] {
        switch modo {
        case .directo: return sesion.categoriasDirecto
        case .cine: return sesion.categoriasCine
        case .series: return sesion.categoriasSeries
        }
    }

    private var listaCategorias: some View {
        List(categorias) { cat in
            Button(cat.nombre) { categoria = cat.id }
        }
    }

    private var contenido: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack {
                        Button(String(localized: "catalogo.todo")) { categoria = "" }
                        ForEach(categorias) { cat in
                            Button(cat.nombre) { categoria = cat.id }
                        }
                    }
                    .padding(.horizontal)
                }

                if modo == .directo {
                    ForEach(canalesFiltrados) { canal in
                        Button {
                            Task { await sesion.abrir(canal: canal) }
                        } label: {
                            TarjetaCanal(canal: canal, favorito: sesion.favoritos.contains("live:\(canal.id)"))
                        }
                        #if os(tvOS)
                        .buttonStyle(.card)
                        #endif
                        .contextMenu {
                            Button(String(localized: "catalogo.favorito")) {
                                sesion.alternarFavorito("live:\(canal.id)")
                            }
                            Button(String(localized: "catalogo.guia")) {
                                canalGuia = canal
                                Task { guia = await sesion.guia(de: canal) }
                            }
                        }
                    }
                    if let canalGuia {
                        Text(canalGuia.nombre).font(.headline).padding(.horizontal)
                        ForEach(guia) { programa in
                            Text("\(programa.inicio)  \(programa.titulo)")
                                .padding(.horizontal)
                        }
                    }
                } else {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: anchoTarjeta), spacing: 16)], spacing: 16) {
                        ForEach(titulosFiltrados) { titulo in
                            if modo == .series {
                                NavigationLink {
                                    SerieVista(serie: titulo)
                                } label: {
                                    TarjetaTitulo(titulo: titulo)
                                }
                            } else {
                                Button {
                                    Task { await sesion.abrir(titulo: titulo) }
                                } label: {
                                    TarjetaTitulo(titulo: titulo)
                                }
                            }
                        }
                    }
                    .padding()
                }
            }
        }
    }

    private var anchoTarjeta: CGFloat {
        #if os(tvOS)
        260
        #else
        140
        #endif
    }

    private var canalesFiltrados: [Canal] {
        categoria.isEmpty ? sesion.canales : sesion.canales.filter { $0.categoriaId == categoria }
    }

    private var titulosFiltrados: [Titulo] {
        let base = modo == .series ? sesion.series : sesion.peliculas
        return categoria.isEmpty ? base : base.filter { $0.categoriaId == categoria }
    }
}

struct SerieVista: View {
    @EnvironmentObject private var sesion: SesionApp
    let serie: Titulo
    @State private var episodios: [Episodio] = []

    var body: some View {
        List(episodios) { episodio in
            Button(episodio.nombre.isEmpty ? "E\(episodio.numero)" : episodio.nombre) {
                Task { await sesion.abrir(episodio: episodio, serie: serie) }
            }
        }
        .navigationTitle(serie.nombre)
        .task { episodios = await sesion.episodios(de: serie) }
    }
}

struct TarjetaCanal: View {
    let canal: Canal
    var favorito: Bool

    var body: some View {
        HStack(spacing: 14) {
            AsyncImage(url: URL(string: canal.logo)) { imagen in
                imagen.resizable().scaledToFit()
            } placeholder: {
                Color.white.opacity(0.08)
            }
            .frame(width: lado, height: lado)
            .clipShape(RoundedRectangle(cornerRadius: 10))
            VStack(alignment: .leading) {
                Text(canal.nombre).font(letra)
                if favorito {
                    Text(String(localized: "catalogo.enFavoritos")).font(.caption).foregroundStyle(.secondary)
                }
            }
            Spacer()
        }
        .padding(12)
        .background(Color.white.opacity(0.06))
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .padding(.horizontal)
        #if os(tvOS)
        .focusable()
        #endif
    }

    private var lado: CGFloat {
        #if os(tvOS)
        84
        #else
        48
        #endif
    }

    private var letra: Font {
        #if os(tvOS)
        .title3
        #else
        .body
        #endif
    }
}

struct TarjetaTitulo: View {
    let titulo: Titulo

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            AsyncImage(url: URL(string: titulo.cartel)) { imagen in
                imagen.resizable().scaledToFill()
            } placeholder: {
                Color.white.opacity(0.08)
            }
            .frame(height: alto)
            .clipped()
            .clipShape(RoundedRectangle(cornerRadius: 12))
            Text(titulo.nombre).lineLimit(2).font(.subheadline)
        }
        #if os(tvOS)
        .focusable()
        #endif
    }

    private var alto: CGFloat {
        #if os(tvOS)
        320
        #else
        190
        #endif
    }
}
