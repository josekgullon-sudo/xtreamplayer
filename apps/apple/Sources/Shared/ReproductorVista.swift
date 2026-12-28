import AVFoundation
import AVKit
import SwiftUI
import UIKit

struct ReproductorVista: View {
    @EnvironmentObject private var sesion: SesionApp
    @Environment(\.dismiss) private var cerrar
    let pedido: PedidoReproduccion
    @StateObject private var motor = MotorVLC()
    @State private var audios: [String] = []
    @State private var subtitulos: [String] = []
    @State private var mandos = true

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            if VistaPrevia.activa {
                ReservaArte(titulo: pedido.titulo, simbolo: pedido.esDirecto ? "tv" : "film")
                    .ignoresSafeArea()
            } else {
                PantallaVLC(motor: motor)
                    .ignoresSafeArea()
            }

            if mandos {
                VStack {
                    HStack(alignment: .center, spacing: 12) {
                        Button {
                            Task { await guardar(forzar: true) }
                            sesion.reproduciendo = nil
                            cerrar()
                        } label: {
                            Image(systemName: "xmark")
                                .font(.headline.weight(.bold))
                                .foregroundStyle(.white)
                                .frame(width: 44, height: 44)
                                .background(.black.opacity(0.55))
                                .clipShape(Circle())
                        }
                        .accessibilityLabel(String(localized: "comun.cerrar"))

                        VStack(alignment: .leading, spacing: 2) {
                            Text(pedido.titulo)
                                .font(.headline)
                                .foregroundStyle(.white)
                                .lineLimit(1)
                            if pedido.esDirecto {
                                Text(String(localized: "reproductor.directo"))
                                    .font(.caption2.weight(.bold))
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 3)
                                    .background(Tema.carmesi)
                                    .clipShape(Capsule())
                            }
                        }
                        Spacer()
                        #if os(iOS)
                        SelectorAirPlay()
                            .frame(width: 44, height: 44)
                        #endif
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 12)

                    Spacer()

                    if let fallo = motor.fallo {
                        Text(fallo)
                            .padding()
                            .background(.black.opacity(0.7))
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                            .padding()
                    }

                    HStack(spacing: 28) {
                        if !pedido.esDirecto {
                            Button { motor.saltar(a: max(0, motor.segundoActual - 10)) } label: {
                                Image(systemName: "gobackward.10").font(.title)
                            }
                        }
                        Button {
                            if motor.reproduciendo {
                                motor.pausar()
                            } else {
                                motor.reproducir()
                            }
                        } label: {
                            Image(systemName: motor.reproduciendo ? "pause.fill" : "play.fill")
                                .font(.title)
                                .frame(width: 64, height: 64)
                                .background(.white.opacity(0.16))
                                .clipShape(Circle())
                        }
                        if !pedido.esDirecto {
                            Button { motor.saltar(a: motor.segundoActual + 10) } label: {
                                Image(systemName: "goforward.10").font(.title)
                            }
                        }
                    }
                    .foregroundStyle(.white)
                    .padding(.bottom, 28)

                    if !audios.isEmpty || !subtitulos.isEmpty {
                        HStack {
                            if !audios.isEmpty {
                                Menu(String(localized: "reproductor.audio")) {
                                    ForEach(Array(audios.enumerated()), id: \.offset) { indice, nombre in
                                        Button(nombre) { motor.elegirAudio(indice) }
                                    }
                                }
                            }
                            if !subtitulos.isEmpty {
                                Menu(String(localized: "reproductor.subtitulos")) {
                                    Button(String(localized: "reproductor.sinSubtitulos")) { motor.elegirSubtitulo(nil) }
                                    ForEach(Array(subtitulos.enumerated()), id: \.offset) { indice, nombre in
                                        Button(nombre) { motor.elegirSubtitulo(indice) }
                                    }
                                }
                            }
                        }
                        .padding(.bottom, 16)
                    }
                }
            }
        }
        .background(Color.black)
        .onTapGesture { mandos.toggle() }
        .onAppear {
            if !VistaPrevia.activa {
                motor.cargar(url: pedido.url, galleta: pedido.galleta)
                motor.reproducir()
            }
        }
        .task {
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 15_000_000_000)
                await guardar(forzar: false)
                audios = motor.pistasAudio()
                subtitulos = motor.pistasSubtitulos()
            }
        }
        .onDisappear { motor.detener() }
        #if os(iOS)
        .statusBarHidden(true)
        #endif
    }

    private func guardar(forzar: Bool) async {
        let segundo = motor.segundoActual
        let duracion = motor.duracion
        guard forzar || segundo > 5 else { return }
        var visto = pedido.visto
        visto.segundo = segundo.isFinite ? segundo : 0
        visto.duracion = duracion.isFinite ? duracion : 0
        if sesion.origen == .gestionada {
            await ClienteCasa.compartido.apuntarVisto(visto)
        }
    }
}

/// VLC pinta sobre una vista propia. Los mandos siguen siendo los nuestros:
/// los del sistema se montaban encima de Cerrar y de AirPlay.
struct PantallaVLC: UIViewRepresentable {
    @ObservedObject var motor: MotorVLC

    func makeUIView(context: Context) -> UIView {
        let vista = UIView()
        vista.backgroundColor = .black
        motor.player.drawable = vista
        return vista
    }

    func updateUIView(_ vista: UIView, context: Context) {
        motor.player.drawable = vista
    }
}

#if os(iOS)
struct SelectorAirPlay: UIViewRepresentable {
    func makeUIView(context: Context) -> AVRoutePickerView {
        let vista = AVRoutePickerView()
        vista.prioritizesVideoDevices = true
        vista.tintColor = .white
        vista.activeTintColor = UIColor(red: 0.96, green: 0.15, blue: 0.23, alpha: 1)
        return vista
    }

    func updateUIView(_ uiView: AVRoutePickerView, context: Context) {}
}
#endif
