import SwiftUI

struct BusquedaVista: View {
    @EnvironmentObject private var sesion: SesionApp
    @State private var consulta = ""

    var body: some View {
        List {
            ForEach(canales) { canal in
                Button(canal.nombre) { Task { await sesion.abrir(canal: canal) } }
            }
            ForEach(titulos) { titulo in
                Button(titulo.nombre) { Task { await sesion.abrir(titulo: titulo) } }
            }
        }
        .navigationTitle(String(localized: "pestana.buscar"))
        .searchable(text: $consulta, prompt: String(localized: "buscar.pista"))
    }

    private var canales: [Canal] {
        guard !consulta.isEmpty else { return [] }
        return sesion.canales.filter { $0.nombre.localizedCaseInsensitiveContains(consulta) }
    }

    private var titulos: [Titulo] {
        guard !consulta.isEmpty else { return [] }
        return (sesion.peliculas + sesion.series).filter { $0.nombre.localizedCaseInsensitiveContains(consulta) }
    }
}

struct AjustesVista: View {
    @EnvironmentObject private var sesion: SesionApp

    var body: some View {
        Form {
            Section(String(localized: "ajustes.lista")) {
                Text(sesion.marca.isEmpty ? String(localized: "ajustes.listaPropia") : sesion.marca)
            }
            Section {
                Text(String(localized: "onboarding.sinContenido"))
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Button(String(localized: "ajustes.salir"), role: .destructive) {
                Task { await sesion.cerrar() }
            }
        }
        .navigationTitle(String(localized: "pestana.ajustes"))
    }
}
