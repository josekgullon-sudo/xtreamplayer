import SwiftUI

struct OnboardingVista: View {
    @EnvironmentObject private var sesion: SesionApp
    @State private var hoja: HojaEntrada?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    Spacer(minLength: 24)
                    MarcaTitulo(tamano: .system(size: 40, weight: .bold))
                    Text(String(localized: "onboarding.titulo"))
                        .font(.title2.weight(.semibold))
                    Text(String(localized: "onboarding.texto"))
                        .foregroundStyle(Tema.textoDim)
                        .fixedSize(horizontal: false, vertical: true)

                    VStack(spacing: 12) {
                        Button(String(localized: "onboarding.anadirLista")) { hoja = .lista }
                            .buttonStyle(BotonMarca())
                        Button(String(localized: "onboarding.entrar")) { hoja = .acceso }
                            .buttonStyle(BotonMarca(secundario: true))
                        Button(String(localized: "onboarding.vincular")) { hoja = .codigo }
                            .buttonStyle(BotonMarca(secundario: true))
                    }
                    .padding(.top, 8)

                    if sesion.cargando {
                        CargaCatalogo(etapa: sesion.etapaCarga)
                            .frame(height: 140)
                    }
                    if !sesion.aviso.isEmpty {
                        Text(sesion.aviso)
                            .font(.subheadline)
                            .foregroundStyle(Tema.carmesiVivo)
                    }

                    Text(String(localized: "onboarding.sinContenido"))
                        .font(.footnote)
                        .foregroundStyle(Tema.textoDim)
                        .padding(.top, 12)
                }
                .padding(28)
                .frame(maxWidth: 720, alignment: .leading)
            }
            .fondoApp()
            .sheet(item: $hoja) { cual in
                EntradaVista(hoja: cual)
                    .environmentObject(sesion)
            }
            .onAppear {
                if VistaPrevia.activa && VistaPrevia.pantalla == "lista" { hoja = .lista }
                if VistaPrevia.activa && VistaPrevia.pantalla == "login" { hoja = .acceso }
            }
        }
    }
}

enum HojaEntrada: String, Identifiable {
    case lista, codigo, acceso
    var id: String { rawValue }
}
