import SwiftUI

struct EntradaVista: View {
    @EnvironmentObject private var sesion: SesionApp
    @Environment(\.dismiss) private var cerrar
    let hoja: HojaEntrada

    @State private var usuario = ""
    @State private var clave = ""
    @State private var servidor = ""
    @State private var m3u = ""
    @State private var modoXtream = true
    @State private var codigo = ""
    @State private var estadoCodigo = ""

    var body: some View {
        NavigationStack {
            Form {
                switch hoja {
                case .acceso:
                    TextField(String(localized: "entrada.usuario"), text: $usuario)
                        #if os(iOS)
                        .textContentType(.username)
                        .textInputAutocapitalization(.never)
                        #endif
                        .autocorrectionDisabled()
                    SecureField(String(localized: "entrada.clave"), text: $clave)
                    Button(String(localized: "entrada.entrar")) {
                        Task {
                            await sesion.entrarProveedor(usuario: usuario, clave: clave)
                            if sesion.dentro { cerrar() }
                        }
                    }
                case .lista:
                    Picker(String(localized: "entrada.tipo"), selection: $modoXtream) {
                        Text("Xtream").tag(true)
                        Text("M3U").tag(false)
                    }
                    if modoXtream {
                        TextField(String(localized: "entrada.servidor"), text: $servidor)
                            .autocorrectionDisabled()
                        TextField(String(localized: "entrada.usuario"), text: $usuario)
                            .autocorrectionDisabled()
                        SecureField(String(localized: "entrada.clave"), text: $clave)
                    } else {
                        TextField(String(localized: "entrada.m3u"), text: $m3u)
                            .autocorrectionDisabled()
                    }
                    Button(String(localized: "entrada.abrirLista")) {
                        Task {
                            if modoXtream {
                                await sesion.entrarListaPropia(servidor: servidor, usuario: usuario, clave: clave)
                            } else {
                                await sesion.entrarM3U(m3u)
                            }
                            if sesion.aviso.isEmpty { cerrar() }
                        }
                    }
                case .codigo:
                    Text(String(localized: "entrada.codigoAyuda"))
                        .foregroundStyle(.secondary)
                    if codigo.isEmpty {
                        ProgressView()
                    } else {
                        Text(codigo)
                            .font(.system(size: 44, weight: .bold, design: .monospaced))
                            .frame(maxWidth: .infinity)
                    }
                    if !estadoCodigo.isEmpty {
                        Text(estadoCodigo).foregroundStyle(.secondary)
                    }
                }
                if sesion.cargando { ProgressView() }
                if !sesion.aviso.isEmpty { Text(sesion.aviso).foregroundStyle(.orange) }
            }
            .navigationTitle(titulo)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(String(localized: "comun.cerrar")) { cerrar() }
                }
            }
            .task {
                if hoja == .codigo { await vigilarCodigo() }
            }
        }
    }

    private var titulo: String {
        switch hoja {
        case .acceso: return String(localized: "onboarding.entrar")
        case .lista: return String(localized: "onboarding.anadirLista")
        case .codigo: return String(localized: "onboarding.vincular")
        }
    }

    private func vigilarCodigo() async {
        do {
            codigo = try await ClienteCasa.compartido.pedirCodigo(aparato: sesion.llaveAparato())
            while !Task.isCancelled {
                try await Task.sleep(nanoseconds: 3_000_000_000)
                let estado = try await ClienteCasa.compartido.estadoCodigo(codigo)
                estadoCodigo = estado
                if estado == "listo" {
                    let yo = try await ClienteCasa.compartido.yo()
                    sesion.marca = yo.marca
                    sesion.origen = .gestionada
                    UserDefaults.standard.set(OrigenLista.gestionada.rawValue, forKey: "origen.v1")
                    await sesion.cargarCatalogo(tipoGestionado: yo.tipo)
                    cerrar()
                    return
                }
                if estado == "caducado" || estado == "sin-hueco" { return }
            }
        } catch {
            sesion.aviso = error.localizedDescription
        }
    }
}
