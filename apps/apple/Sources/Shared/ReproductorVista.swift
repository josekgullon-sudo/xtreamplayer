import AVFoundation
import AVKit
import SwiftUI
import UIKit

struct ReproductorVista: View {
    @EnvironmentObject private var sesion: SesionApp
    @Environment(\.dismiss) private var cerrar
    let pedido: PedidoReproduccion
    @StateObject private var motor = MotorAV()
    @State private var audios: [String] = []
    @State private var subtitulos: [String] = []

    var body: some View {
        ZStack(alignment: .top) {
            PantallaSistema(reproductor: motor.reproductor)
                .ignoresSafeArea()
            VStack {
                HStack {
                    Button(String(localized: "comun.cerrar")) {
                        Task { await guardar(forzar: true) }
                        sesion.reproduciendo = nil
                        cerrar()
                    }
                    .padding(10)
                    .background(.black.opacity(0.55))
                    .clipShape(Capsule())
                    Spacer()
                    #if os(iOS)
                    SelectorAirPlay()
                        .frame(width: 44, height: 44)
                    #endif
                }
                .padding()
                Spacer()
                if let fallo = motor.fallo {
                    Text(fallo)
                        .padding()
                        .background(.black.opacity(0.7))
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                        .padding()
                }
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
                    .padding()
                }
            }
        }
        .background(Color.black)
        .onAppear {
            motor.cargar(url: pedido.url, galleta: pedido.galleta)
            motor.reproducir()
        }
        .task {
            // Seguir viendo se apunta cada 15 s, igual que en la web.
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 15_000_000_000)
                await guardar(forzar: false)
                audios = motor.pistasAudio()
                subtitulos = motor.pistasSubtitulos()
            }
        }
        .onDisappear {
            motor.pausar()
        }
    }

    private func guardar(forzar: Bool) async {
        let segundo = motor.reproductor.currentTime().seconds
        let duracion = motor.reproductor.currentItem?.duration.seconds ?? 0
        guard forzar || segundo > 5 else { return }
        var visto = pedido.visto
        visto.segundo = segundo.isFinite ? segundo : 0
        visto.duracion = duracion.isFinite ? duracion : 0
        if sesion.origen == .gestionada {
            await ClienteCasa.compartido.apuntarVisto(visto)
        }
    }
}

/// AVPlayerViewController trae Picture-in-Picture y los mandos del sistema.
struct PantallaSistema: UIViewControllerRepresentable {
    let reproductor: AVPlayer

    func makeUIViewController(context: Context) -> AVPlayerViewController {
        let pantalla = AVPlayerViewController()
        pantalla.player = reproductor
        pantalla.allowsPictureInPicturePlayback = true
        #if os(iOS)
        pantalla.canStartPictureInPictureAutomaticallyFromInline = true
        #endif
        return pantalla
    }

    func updateUIViewController(_ pantalla: AVPlayerViewController, context: Context) {
        pantalla.player = reproductor
    }
}

#if os(iOS)
struct SelectorAirPlay: UIViewRepresentable {
    func makeUIView(context: Context) -> AVRoutePickerView {
        let vista = AVRoutePickerView()
        vista.prioritizesVideoDevices = true
        return vista
    }

    func updateUIView(_ uiView: AVRoutePickerView, context: Context) {}
}
#endif
