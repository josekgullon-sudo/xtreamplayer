import SwiftUI

struct EntradaVista: View {
    @EnvironmentObject private var sesion: SesionApp
    @Environment(\.dismiss) private var cerrar
    let hoja: HojaEntrada

    @State private var usuario = ""
    @State private var clave = ""
    @State private var servidor = ""
    @State private var m3u = ""
    @State private var modoXtream = false
    @State private var codigo = ""
    @State private var estadoCodigo = ""

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    Text(subtitulo)
                        .font(.subheadline)
                        .foregroundStyle(Tema.textoDim)

                    switch hoja {
                    case .acceso:
                        campo(String(localized: "entrada.usuario"), texto: $usuario, secreto: false)
                        campo(String(localized: "entrada.clave"), texto: $clave, secreto: true)
                        Button(String(localized: "entrada.entrar")) {
                            Task {
                                await sesion.entrarProveedor(usuario: usuario, clave: clave)
                                if sesion.dentro { cerrar() }
                            }
                        }
                        .buttonStyle(BotonMarca())
                        .disabled(usuario.isEmpty || clave.isEmpty || sesion.cargando)
                    case .lista:
                        HStack(spacing: 8) {
                            ChipCategoria(titulo: "M3U", activo: !modoXtream) { modoXtream = false }
                            ChipCategoria(titulo: "Xtream", activo: modoXtream) { modoXtream = true }
                        }
                        if modoXtream {
                            campo(String(localized: "entrada.servidor"), texto: $servidor, secreto: false)
                            campo(String(localized: "entrada.usuario"), texto: $usuario, secreto: false)
                            campo(String(localized: "entrada.clave"), texto: $clave, secreto: true)
                        } else {
                            campo(String(localized: "entrada.m3u"), texto: $m3u, secreto: false)
                            Text(String(localized: "entrada.m3uAyuda"))
                                .font(.footnote)
                                .foregroundStyle(Tema.textoDim)
                        }
                        Button(String(localized: "entrada.abrirLista")) {
                            Task {
                                if modoXtream {
                                    await sesion.entrarListaPropia(servidor: servidor, usuario: usuario, clave: clave)
                                } else {
                                    await sesion.entrarM3U(m3u)
                                }
                                if sesion.dentro && sesion.aviso.isEmpty { cerrar() }
                            }
                        }
                        .buttonStyle(BotonMarca())
                        .disabled(sesion.cargando)
                    case .codigo:
                        Text(String(localized: "entrada.codigoAyuda"))
                            .foregroundStyle(Tema.textoDim)
                        if codigo.isEmpty {
                            ProgressView().tint(Tema.carmesi).frame(maxWidth: .infinity)
                        } else {
                            Text(codigo)
                                .font(.system(size: 44, weight: .bold, design: .monospaced))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                        }
                        if !estadoCodigo.isEmpty {
                            Text(estadoCodigo).foregroundStyle(Tema.textoDim)
                        }
                    }

                    if sesion.cargando {
                        CargaCatalogo(etapa: sesion.etapaCarga)
                            .frame(height: 120)
                    }
                    if !sesion.aviso.isEmpty {
                        Text(sesion.aviso).foregroundStyle(Tema.carmesiVivo)
                    }
                }
                .padding(24)
            }
            .fondoApp()
            .navigationTitle(titulo)
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(String(localized: "comun.cerrar")) { cerrar() }
                }
            }
            .task {
                if hoja == .codigo { await vigilarCodigo() }
            }
            .onAppear {
                if VistaPrevia.activa && hoja == .lista {
                    m3u = "https://demo.totalplayer.test/lista.m3u"
                }
                if VistaPrevia.activa && hoja == .acceso {
                    usuario = "demo"
                }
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

    private var subtitulo: String {
        switch hoja {
        case .acceso: return String(localized: "entrada.accesoAyuda")
        case .lista: return String(localized: "entrada.listaAyuda")
        case .codigo: return String(localized: "entrada.codigoAyuda")
        }
    }

    @ViewBuilder
    private func campo(_ titulo: String, texto: Binding<String>, secreto: Bool) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(titulo).font(.caption.weight(.semibold)).foregroundStyle(Tema.textoDim)
            Group {
                if secreto {
                    SecureField(titulo, text: texto)
                } else {
                    TextField(titulo, text: texto)
                        #if os(iOS)
                        .textInputAutocapitalization(.never)
                        .keyboardType(titulo == String(localized: "entrada.m3u") || titulo == String(localized: "entrada.servidor") ? .URL : .default)
                        #endif
                        .autocorrectionDisabled()
                }
            }
            .padding(14)
            .background(Tema.elevado)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(Tema.borde, lineWidth: 1)
            )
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
