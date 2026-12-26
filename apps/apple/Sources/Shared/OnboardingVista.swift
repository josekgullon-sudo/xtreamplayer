import SwiftUI

struct OnboardingVista: View {
    @EnvironmentObject private var sesion: SesionApp
    @State private var hoja: HojaEntrada?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    Text("TOTALplayer")
                        .font(.largeTitle.weight(.bold))
                    Text(String(localized: "onboarding.titulo"))
                        .font(.title2.weight(.semibold))
                    Text(String(localized: "onboarding.texto"))
                        .foregroundStyle(.secondary)
                    Text(String(localized: "onboarding.sinContenido"))
                        .font(.footnote)
                        .foregroundStyle(.secondary)

                    Button(String(localized: "onboarding.anadirLista")) { hoja = .lista }
                        .buttonStyle(BotonMarca())
                    Button(String(localized: "onboarding.vincular")) { hoja = .codigo }
                        .buttonStyle(BotonMarca(secundario: true))
                    Button(String(localized: "onboarding.entrar")) { hoja = .acceso }
                        .buttonStyle(BotonMarca(secundario: true))

                    if !sesion.aviso.isEmpty {
                        Text(sesion.aviso).foregroundStyle(.orange)
                    }
                }
                .padding(28)
                .frame(maxWidth: 720, alignment: .leading)
            }
            .sheet(item: $hoja) { cual in
                EntradaVista(hoja: cual)
                    .environmentObject(sesion)
            }
        }
    }
}

enum HojaEntrada: String, Identifiable {
    case lista, codigo, acceso
    var id: String { rawValue }
}

struct BotonMarca: ButtonStyle {
    var secundario = false
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(secundario ? Color.white.opacity(0.08) : Color("Carmesi"))
            .foregroundStyle(.white)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .opacity(configuration.isPressed ? 0.8 : 1)
    }
}
