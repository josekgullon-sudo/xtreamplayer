import SwiftUI

struct RaizVista: View {
    @EnvironmentObject private var sesion: SesionApp

    var body: some View {
        Group {
            if sesion.dentro {
                PrincipalVista()
            } else {
                OnboardingVista()
            }
        }
        .fondoApp()
        .task { await sesion.reanudarSiHaySesion() }
        #if os(iOS)
        .fullScreenCover(item: $sesion.reproduciendo) { pedido in
            ReproductorVista(pedido: pedido)
                .environmentObject(sesion)
        }
        #else
        .overlay {
            if let pedido = sesion.reproduciendo {
                ReproductorVista(pedido: pedido)
                    .environmentObject(sesion)
            }
        }
        #endif
    }
}

struct PrincipalVista: View {
    @EnvironmentObject private var sesion: SesionApp
    #if os(iOS)
    @State private var pestana: PestanaApp = .inicio
    @State private var ajustes = false
    #endif

    var body: some View {
        #if os(tvOS)
        TabView {
            NavigationStack { InicioVista(abrirAjustes: {}) }
                .tabItem { Label(String(localized: "pestana.inicio"), systemImage: "house") }
            NavigationStack { CatalogoVista(modo: .directo) }
                .tabItem { Label(String(localized: "pestana.directo"), systemImage: "tv") }
            NavigationStack { CatalogoVista(modo: .cine) }
                .tabItem { Label(String(localized: "pestana.cine"), systemImage: "film") }
            NavigationStack { CatalogoVista(modo: .series) }
                .tabItem { Label(String(localized: "pestana.series"), systemImage: "play.rectangle.on.rectangle") }
            NavigationStack { BusquedaVista() }
                .tabItem { Label(String(localized: "pestana.buscar"), systemImage: "magnifyingglass") }
            NavigationStack { AjustesVista() }
                .tabItem { Label(String(localized: "pestana.ajustes"), systemImage: "gearshape") }
        }
        #else
        ZStack(alignment: .bottom) {
            Group {
                switch pestana {
                case .inicio:
                    NavigationStack { InicioVista(abrirAjustes: { ajustes = true }) }
                case .directo:
                    NavigationStack { CatalogoVista(modo: .directo) }
                case .cine:
                    NavigationStack { CatalogoVista(modo: .cine) }
                case .series:
                    NavigationStack { CatalogoVista(modo: .series) }
                case .buscar:
                    NavigationStack { BusquedaVista() }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            if !sesion.ocultarPestanas {
                CapsulaPestanas(pestana: $pestana)
            }
        }
        .sheet(isPresented: $ajustes) {
            NavigationStack { AjustesVista() }
                .environmentObject(sesion)
        }
        .onAppear {
            switch VistaPrevia.pantalla {
            case "directo": pestana = .directo
            case "cine", "fichaPeli": pestana = .cine
            case "series", "fichaSerie": pestana = .series
            case "buscar", "buscarVacio": pestana = .buscar
            case "ajustes": ajustes = true
            default: pestana = .inicio
            }
        }
        #endif
    }
}
