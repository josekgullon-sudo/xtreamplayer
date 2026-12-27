import SwiftUI

struct BusquedaVista: View {
    @EnvironmentObject private var sesion: SesionApp
    @State private var consulta = ""

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                if consulta.isEmpty {
                    EstadoVacio(
                        icono: "magnifyingglass",
                        titulo: String(localized: "buscar.vacioTitulo"),
                        texto: String(localized: "buscar.vacioTexto")
                    )
                    favoritos
                } else {
                    if !canales.isEmpty {
                        Text(String(localized: "pestana.directo")).font(.title3.weight(.bold)).padding(.horizontal, 20)
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 104), spacing: 12)], spacing: 12) {
                            ForEach(canales.prefix(40)) { canal in
                                Button { Task { await sesion.abrir(canal: canal) } } label: {
                                    TarjetaCanal(canal: canal, favorito: sesion.favoritos.contains("live:\(canal.id)"))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.horizontal, 16)
                    }
                    if !peliculas.isEmpty {
                        Text(String(localized: "pestana.cine")).font(.title3.weight(.bold)).padding(.horizontal, 20)
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 110), spacing: 12)], spacing: 12) {
                            ForEach(peliculas.prefix(40)) { titulo in
                                NavigationLink {
                                    FichaPeliculaVista(titulo: titulo)
                                } label: {
                                    TarjetaTitulo(titulo: titulo)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.horizontal, 16)
                    }
                    if !series.isEmpty {
                        Text(String(localized: "pestana.series")).font(.title3.weight(.bold)).padding(.horizontal, 20)
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 110), spacing: 12)], spacing: 12) {
                            ForEach(series.prefix(40)) { titulo in
                                NavigationLink {
                                    FichaSerieVista(serie: titulo)
                                } label: {
                                    TarjetaTitulo(titulo: titulo)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.horizontal, 16)
                    }
                    if canales.isEmpty && peliculas.isEmpty && series.isEmpty {
                        EstadoVacio(icono: "magnifyingglass", titulo: String(localized: "buscar.nadaTitulo"), texto: String(localized: "buscar.nadaTexto"))
                    }
                }
            }
            .padding(.bottom, 110)
        }
        .fondoApp()
        .navigationTitle(String(localized: "pestana.buscar"))
        .searchable(text: $consulta, prompt: String(localized: "buscar.pista"))
        .onAppear {
            if VistaPrevia.activa && VistaPrevia.pantalla == "buscar" {
                consulta = "Marea"
            }
        }
    }

    @ViewBuilder
    private var favoritos: some View {
        let canalesFav = sesion.canales.filter { sesion.favoritos.contains("live:\($0.id)") }
        let cineFav = sesion.peliculas.filter { sesion.favoritos.contains("pelicula:\($0.id)") }
        if !canalesFav.isEmpty || !cineFav.isEmpty {
            Text(String(localized: "buscar.favoritos")).font(.title3.weight(.bold)).padding(.horizontal, 20)
            FilaHorizontal(titulo: "", items: canalesFav) { canal in
                Button { Task { await sesion.abrir(canal: canal) } } label: {
                    TarjetaCanal(canal: canal, favorito: true).frame(width: 120)
                }
                .buttonStyle(.plain)
            }
            FilaHorizontal(titulo: "", items: cineFav) { titulo in
                NavigationLink { FichaPeliculaVista(titulo: titulo) } label: {
                    TarjetaTitulo(titulo: titulo, favorito: true).frame(width: 120)
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var canales: [Canal] {
        guard !consulta.isEmpty else { return [] }
        return sesion.canales.filter { $0.nombre.localizedCaseInsensitiveContains(consulta) }
    }

    private var peliculas: [Titulo] {
        guard !consulta.isEmpty else { return [] }
        return sesion.peliculas.filter { $0.nombre.localizedCaseInsensitiveContains(consulta) }
    }

    private var series: [Titulo] {
        guard !consulta.isEmpty else { return [] }
        return sesion.series.filter { $0.nombre.localizedCaseInsensitiveContains(consulta) }
    }
}

struct AjustesVista: View {
    @EnvironmentObject private var sesion: SesionApp
    @Environment(\.dismiss) private var cerrar

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                bloque(String(localized: "ajustes.lista")) {
                    fila(icono: "list.bullet.rectangle", titulo: sesion.marca.isEmpty ? String(localized: "ajustes.listaPropia") : sesion.marca, detalle: resumen)
                }
                bloque(String(localized: "ajustes.catalogo")) {
                    fila(icono: "tv", titulo: String(localized: "pestana.directo"), detalle: "\(sesion.canales.count)")
                    fila(icono: "film", titulo: String(localized: "pestana.cine"), detalle: "\(sesion.peliculas.count)")
                    fila(icono: "play.rectangle.on.rectangle", titulo: String(localized: "pestana.series"), detalle: "\(sesion.series.count)")
                }
                Button(String(localized: "ajustes.recargar")) {
                    Task {
                        await sesion.cargarCatalogo(tipoGestionado: sesion.origen == .m3uPropio ? "m3u" : "xtream")
                    }
                }
                .buttonStyle(BotonMarca(secundario: true))

                Text(String(localized: "onboarding.sinContenido"))
                    .font(.footnote)
                    .foregroundStyle(Tema.textoDim)

                Button(String(localized: "ajustes.salir"), role: .destructive) {
                    Task {
                        await sesion.cerrar()
                        cerrar()
                    }
                }
                .buttonStyle(BotonMarca())
            }
            .padding(20)
            .padding(.bottom, 40)
        }
        .fondoApp()
        .navigationTitle(String(localized: "pestana.ajustes"))
        #if os(iOS)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button(String(localized: "comun.cerrar")) { cerrar() }
            }
        }
        #endif
    }

    private var resumen: String {
        switch sesion.origen {
        case .m3uPropio: return "M3U"
        case .xtreamPropio: return "Xtream"
        case .gestionada: return String(localized: "ajustes.gestionada")
        case .none: return ""
        }
    }

    private func bloque(_ titulo: String, @ViewBuilder contenido: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(titulo).font(.caption.weight(.semibold)).foregroundStyle(Tema.textoDim)
            VStack(spacing: 0) { contenido() }
                .background(Tema.elevado)
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
    }

    private func fila(icono: String, titulo: String, detalle: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icono)
                .frame(width: 32, height: 32)
                .background(Tema.carmesi.opacity(0.18))
                .foregroundStyle(Tema.carmesiVivo)
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            Text(titulo)
            Spacer()
            Text(detalle).foregroundStyle(Tema.textoDim)
        }
        .padding(14)
    }
}
