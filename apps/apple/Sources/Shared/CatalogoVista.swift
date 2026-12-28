import SwiftUI

enum ModoCatalogo {
    case directo, cine, series
}

struct InicioVista: View {
    @EnvironmentObject private var sesion: SesionApp
    var abrirAjustes: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                HStack {
                    MarcaTitulo(tamano: .title.weight(.bold))
                    Spacer()
                    Button(action: abrirAjustes) {
                        Image(systemName: "gearshape.fill")
                            .font(.title3)
                            .foregroundStyle(Tema.texto)
                            .frame(width: 44, height: 44)
                            .background(Tema.elevado)
                            .clipShape(Circle())
                    }
                    .accessibilityLabel(String(localized: "pestana.ajustes"))
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)

                if sesion.cargando {
                    CargaCatalogo(etapa: sesion.etapaCarga)
                        .frame(minHeight: 220)
                } else if !sesion.aviso.isEmpty && sesion.canales.isEmpty && sesion.peliculas.isEmpty {
                    EstadoVacio(icono: "exclamationmark.triangle", titulo: "No se ha podido cargar", texto: sesion.aviso)
                } else {
                    if let visto = sesion.vistos.first {
                        seguirViendo(visto)
                    }
                    if let peli = PortadaCatalogo.destacado(de: sesion.peliculas.map { sesion.mejorado($0) }) {
                        NavigationLink {
                            FichaPeliculaVista(titulo: peli)
                        } label: {
                            HeroeInicio(titulo: peli)
                        }
                        .buttonStyle(.plain)
                        .padding(.horizontal, 20)
                    }

                    FilaHorizontal(titulo: String(localized: "inicio.directo"), items: Array(sesion.canales.prefix(16))) { canal in
                        Button {
                            Task { await sesion.abrir(canal: canal) }
                        } label: {
                            TarjetaCanal(canal: canal, favorito: sesion.favoritos.contains("live:\(canal.id)"))
                                .frame(width: 132)
                        }
                        .buttonStyle(.plain)
                    }

                    FilaHorizontal(titulo: String(localized: "pestana.cine"), items: Array(sesion.peliculas.prefix(16).map { sesion.mejorado($0) })) { titulo in
                        NavigationLink {
                            FichaPeliculaVista(titulo: titulo)
                        } label: {
                            TarjetaTitulo(titulo: titulo, favorito: sesion.favoritos.contains("pelicula:\(titulo.id)"))
                                .frame(width: 124)
                        }
                        .buttonStyle(.plain)
                    }

                    FilaHorizontal(titulo: String(localized: "pestana.series"), items: Array(sesion.series.prefix(16).map { sesion.mejorado($0) })) { titulo in
                        NavigationLink {
                            FichaSerieVista(serie: titulo)
                        } label: {
                            TarjetaTitulo(titulo: titulo, favorito: sesion.favoritos.contains("serie:\(titulo.id)"))
                                .frame(width: 124)
                        }
                        .buttonStyle(.plain)
                    }

                    if sesion.canales.isEmpty && sesion.peliculas.isEmpty && sesion.series.isEmpty {
                        EstadoVacio(
                            icono: "tray",
                            titulo: String(localized: "inicio.vacioTitulo"),
                            texto: String(localized: "inicio.vacioTexto")
                        )
                    }
                }
            }
            .padding(.bottom, 110)
        }
        .fondoApp()
        .task { await sesion.enriquecerPortadas() }
        #if os(iOS)
        .toolbar(.hidden, for: .navigationBar)
        #endif
    }

    private func seguirViendo(_ visto: Visto) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(String(localized: "inicio.seguir"))
                .font(.title3.weight(.bold))
            HStack(spacing: 12) {
                ArteRemoto(url: visto.cartel, titulo: visto.titulo, simbolo: "play.fill", muestraLeyenda: false)
                    .frame(width: 72, height: 72)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                VStack(alignment: .leading, spacing: 6) {
                    Text(visto.titulo).font(.headline)
                    if visto.duracion > 0 {
                        ProgressView(value: min(visto.segundo / visto.duracion, 1))
                            .tint(Tema.carmesi)
                    }
                }
                Spacer()
            }
            .padding(12)
            .background(Tema.elevado)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .padding(.horizontal, 20)
    }
}

struct HeroeInicio: View {
    let titulo: Titulo

    var body: some View {
        ZStack(alignment: .bottomLeading) {
            ArteRemoto(
                url: titulo.fondo.isEmpty ? titulo.cartel : titulo.fondo,
                titulo: titulo.nombre,
                muestraLeyenda: false
            )
                .frame(height: titulo.fondo.isEmpty ? 220 : 260)
                .frame(maxWidth: .infinity)
                .clipped()
            LinearGradient(colors: [.clear, .black.opacity(0.88)], startPoint: .top, endPoint: .bottom)
            HStack(alignment: .bottom, spacing: 12) {
                if !titulo.fondo.isEmpty, !titulo.cartel.isEmpty {
                    ArteRemoto(url: titulo.cartel, titulo: titulo.nombre)
                        .frame(width: 78, height: 116)
                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                }
                VStack(alignment: .leading, spacing: 8) {
                    Text(titulo.nombre).font(.title.weight(.bold))
                    if !PortadaCatalogo.datosDe(titulo).isEmpty {
                        Text(PortadaCatalogo.datosDe(titulo))
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.white.opacity(0.85))
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                    }
                    if !titulo.sinopsis.isEmpty {
                        Text(titulo.sinopsis).font(.subheadline).lineLimit(2).foregroundStyle(.white.opacity(0.85))
                    }
                    Label(
                        titulo.clase == .serie ? String(localized: "ficha.verSerie") : String(localized: "ficha.reproducir"),
                        systemImage: "play.fill"
                    )
                    .font(.headline)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(Tema.carmesi)
                    .clipShape(Capsule())
                }
            }
            .padding(16)
        }
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
    }
}

struct CatalogoVista: View {
    @EnvironmentObject private var sesion: SesionApp
    let modo: ModoCatalogo
    @State private var categoria = ""
    @State private var consulta = ""
    @State private var verTodo = false

    var body: some View {
        Group {
            if sesion.cargando {
                CargaCatalogo(etapa: sesion.etapaCarga)
            } else if modo != .directo && !verTodo && categoria.isEmpty && consulta.isEmpty && !titulosFiltrados.isEmpty {
                portada
            } else {
                rejilla
            }
        }
        .fondoApp()
        .task {
            if modo != .directo { await sesion.enriquecerPortadas() }
        }
        .navigationTitle(titulo)
        #if os(iOS)
        .navigationBarTitleDisplayMode(.large)
        #endif
        .searchable(text: $consulta, prompt: String(localized: "buscar.pista"))
        .navigationDestination(for: Titulo.self) { titulo in
            if titulo.clase == .serie {
                FichaSerieVista(serie: titulo)
            } else {
                FichaPeliculaVista(titulo: titulo)
            }
        }
        .onAppear {
            if VistaPrevia.pantalla == "fichaPeli", modo == .cine, let primera = sesion.peliculas.first {
                caminoFicha = primera
            }
            if VistaPrevia.pantalla == "fichaSerie", modo == .series {
                caminoFicha = sesion.series.first { $0.nombre == "Casa del agua" } ?? sesion.series.first
            }
        }
        .navigationDestination(item: $caminoFicha) { titulo in
            if titulo.clase == .serie {
                FichaSerieVista(serie: titulo)
            } else {
                FichaPeliculaVista(titulo: titulo)
            }
        }
    }

    @State private var caminoFicha: Titulo?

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

    private var portada: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                chips
                // El destacado va primero, como en Netflix. «Seguir viendo»
                // encima del banner tapaba justo lo que se viene a mirar.
                if let destacado = PortadaCatalogo.destacado(de: titulosVisibles) {
                    NavigationLink(value: destacado) {
                        HeroeInicio(titulo: destacado)
                    }
                    .buttonStyle(.plain)
                    .padding(.horizontal, 20)
                }
                if let visto = seguirDeEsteModo {
                    seguirViendo(visto)
                }
                ForEach(filasPortada) { fila in
                    filaTitulos(fila)
                }
                Button(String(localized: "catalogo.verTodo")) { verTodo = true }
                    .buttonStyle(BotonMarca(secundario: true))
                    .padding(.horizontal, 20)
                CreditoTmdb(visible: sesion.hayTmdb)
            }
            .padding(.bottom, 110)
        }
        .task { await sesion.enriquecerPortadas() }
    }

    private var titulosVisibles: [Titulo] {
        titulosFiltrados.map { sesion.mejorado($0) }
    }

    private var filasPortada: [PortadaCatalogo.Fila] {
        PortadaCatalogo.armar(titulos: titulosVisibles, categorias: categorias).map { fila in
            var copia = fila
            copia.items = fila.items.map { sesion.mejorado($0) }
            if fila.escaparate { copia.items = Array(copia.items.prefix(10)) }
            return copia
        }.filter { $0.items.count >= ($0.escaparate ? 4 : 1) }
    }

    private var seguirDeEsteModo: Visto? {
        let clase = modo == .series ? "serie" : "vod"
        return sesion.vistos.first { $0.clase == clase || (modo == .series && $0.clase == "serie") }
    }

    private func seguirViendo(_ visto: Visto) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(String(localized: "inicio.seguir"))
                .font(.title3.weight(.bold))
            HStack(spacing: 12) {
                ArteRemoto(url: visto.cartel, titulo: visto.titulo, muestraLeyenda: false)
                    .frame(width: 72, height: 72)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                VStack(alignment: .leading, spacing: 6) {
                    Text(visto.titulo).font(.headline)
                    if visto.duracion > 0 {
                        ProgressView(value: min(visto.segundo / max(visto.duracion, 1), 1))
                            .tint(Tema.carmesi)
                    }
                }
                Spacer()
            }
            .padding(12)
            .background(Tema.elevado)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .padding(.horizontal, 20)
    }

    private func filaTitulos(_ fila: PortadaCatalogo.Fila) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(fila.titulo).font(.title3.weight(.bold))
                Spacer()
                if !fila.categoriaId.isEmpty {
                    Button(String(localized: "catalogo.verMas")) {
                        categoria = fila.categoriaId
                    }
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Tema.carmesiVivo)
                }
            }
            .padding(.horizontal, 20)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(alignment: .top, spacing: 12) {
                    ForEach(Array(fila.items.enumerated()), id: \.element.id) { indice, titulo in
                        NavigationLink(value: titulo) {
                            TarjetaTitulo(
                                titulo: titulo,
                                favorito: esFavorito(titulo),
                                puesto: fila.numerada ? indice + 1 : 0
                            )
                            .frame(width: 124)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 20)
            }
        }
    }

    private var rejilla: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                chips
                if modo == .directo {
                    if canalesFiltrados.isEmpty {
                        EstadoVacio(icono: "tv", titulo: String(localized: "directo.vacioTitulo"), texto: vacioTexto)
                    } else {
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: anchoCanal), spacing: 12)], spacing: 14) {
                            ForEach(canalesFiltrados) { canal in
                                Button {
                                    Task { await sesion.abrir(canal: canal) }
                                } label: {
                                    TarjetaCanal(canal: canal, favorito: sesion.favoritos.contains("live:\(canal.id)"))
                                }
                                .buttonStyle(.plain)
                                .contextMenu {
                                    Button(String(localized: "catalogo.favorito")) {
                                        sesion.alternarFavorito("live:\(canal.id)")
                                    }
                                }
                            }
                        }
                        .padding(.horizontal, 16)
                    }
                } else if titulosFiltrados.isEmpty {
                    EstadoVacio(
                        icono: modo == .series ? "play.rectangle.on.rectangle" : "film",
                        titulo: modo == .series ? String(localized: "series.vacioTitulo") : String(localized: "cine.vacioTitulo"),
                        texto: vacioTexto
                    )
                } else {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: anchoTarjeta), spacing: 12)], spacing: 16) {
                        ForEach(titulosVisibles) { titulo in
                            NavigationLink(value: titulo) {
                                TarjetaTitulo(titulo: titulo, favorito: esFavorito(titulo))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 16)
                }
            }
            .padding(.bottom, 110)
        }
    }

    private var chips: some View {
        FilaCategorias(categorias: categorias, categoria: $categoria)
    }

    private var vacioTexto: String {
        if !sesion.aviso.isEmpty { return sesion.aviso }
        return String(localized: "catalogo.vacioTexto")
    }

    private var anchoTarjeta: CGFloat {
        #if os(tvOS)
        220
        #else
        110
        #endif
    }

    private var anchoCanal: CGFloat {
        #if os(tvOS)
        200
        #else
        104
        #endif
    }

    private var canalesFiltrados: [Canal] {
        sesion.canales.filter { canal in
            (categoria.isEmpty || canal.categoriaId == categoria)
                && (consulta.isEmpty || canal.nombre.localizedCaseInsensitiveContains(consulta))
        }
    }

    private var titulosFiltrados: [Titulo] {
        let base = modo == .series ? sesion.series : sesion.peliculas
        return base.filter { titulo in
            (categoria.isEmpty || titulo.categoriaId == categoria)
                && (consulta.isEmpty || titulo.nombre.localizedCaseInsensitiveContains(consulta))
        }
    }

    private func esFavorito(_ titulo: Titulo) -> Bool {
        let llave = titulo.clase == .serie ? "serie:\(titulo.id)" : "pelicula:\(titulo.id)"
        return sesion.favoritos.contains(llave)
    }
}
