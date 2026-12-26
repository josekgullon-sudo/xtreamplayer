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
        .background(Color("Fondo").ignoresSafeArea())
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

    var body: some View {
        #if os(tvOS)
        TabView {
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
        TabView {
            NavigationStack { InicioVista() }
                .tabItem { Label(String(localized: "pestana.inicio"), systemImage: "house") }
            NavigationStack { CatalogoVista(modo: .directo) }
                .tabItem { Label(String(localized: "pestana.directo"), systemImage: "tv") }
            NavigationStack { CatalogoVista(modo: .cine) }
                .tabItem { Label(String(localized: "pestana.cine"), systemImage: "film") }
            NavigationStack { CatalogoVista(modo: .series) }
                .tabItem { Label(String(localized: "pestana.series"), systemImage: "play.rectangle.on.rectangle") }
            NavigationStack { BusquedaVista() }
                .tabItem { Label(String(localized: "pestana.buscar"), systemImage: "magnifyingglass") }
        }
        #endif
    }
}
