import AVFoundation
import AVKit
import SwiftUI
#if os(iOS)
import UIKit
#endif

struct ReproductorVista: View {
    @EnvironmentObject private var sesion: SesionApp
    @Environment(\.dismiss) private var cerrar
    let pedido: PedidoReproduccion
    @StateObject private var motor = MotorAV()
    @State private var audios: [String] = []
    @State private var subtitulos: [String] = []
    @State private var mandos = true
    @State private var usoConversor = false

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            if VistaPrevia.activa {
                ReservaArte(titulo: pedido.titulo, simbolo: pedido.esDirecto ? "tv" : "film")
                    .ignoresSafeArea()
            } else {
                PantallaSistema(reproductor: motor.reproductor)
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
                            Button { motor.saltar(a: max(0, motor.reproductor.currentTime().seconds - 10)) } label: {
                                Image(systemName: "gobackward.10").font(.title)
                            }
                        }
                        Button {
                            if motor.reproductor.timeControlStatus == .playing {
                                motor.pausar()
                            } else {
                                motor.reproducir()
                            }
                        } label: {
                            Image(systemName: motor.reproductor.timeControlStatus == .playing ? "pause.fill" : "play.fill")
                                .font(.title)
                                .frame(width: 64, height: 64)
                                .background(.white.opacity(0.16))
                                .clipShape(Circle())
                        }
                        if !pedido.esDirecto {
                            Button { motor.saltar(a: motor.reproductor.currentTime().seconds + 10) } label: {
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
                arrancar(conConversor: FormatosReproduccion.necesitaConversor(pedido.url, ext: pedido.visto.extensionContenedor))
            }
        }
        .onChange(of: motor.fallo) { _, fallo in
            if fallo != nil { probarConversor() }
        }
        .task {
            // Si el directo enseña imagen y no trae pista de audio, AVPlayer
            // no ha podido con el códec. El conversor lo pasa a AAC.
            try? await Task.sleep(nanoseconds: 4_000_000_000)
            if !VistaPrevia.activa, motor.fallo == nil, motor.tieneVideo(), !motor.tieneAudio() {
                probarConversor()
            }
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 15_000_000_000)
                await guardar(forzar: false)
                audios = motor.pistasAudio()
                subtitulos = motor.pistasSubtitulos()
            }
        }
        .onDisappear { motor.pausar() }
        #if os(iOS)
        .statusBarHidden(true)
        #endif
    }

    private func arrancar(conConversor: Bool) {
        if conConversor, let vale = pedido.vale, let url = FormatosReproduccion.urlConversor(vale: vale) {
            usoConversor = true
            motor.cargar(url: url, galleta: pedido.galleta)
        } else {
            motor.cargar(url: pedido.url, galleta: pedido.galleta)
        }
        motor.reproducir()
    }

    private func probarConversor() {
        guard !usoConversor, let vale = pedido.vale, let url = FormatosReproduccion.urlConversor(vale: vale) else { return }
        usoConversor = true
        motor.cargar(url: url, galleta: pedido.galleta)
        motor.reproducir()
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

/// El reproductor del sistema trae Picture-in-Picture, pero sus mandos
/// chocaban con el botón Cerrar y con AirPlay: en la primera TestFlight
/// «Cerrar» se montaba encima de la X y el icono rojo encima del volumen.
/// Aquí se apagan esos mandos y se pintan los nuestros, sin solapes.
struct PantallaSistema: UIViewControllerRepresentable {
    let reproductor: AVPlayer

    func makeUIViewController(context: Context) -> AVPlayerViewController {
        let pantalla = AVPlayerViewController()
        pantalla.player = reproductor
        pantalla.showsPlaybackControls = false
        pantalla.allowsPictureInPicturePlayback = true
        pantalla.videoGravity = .resizeAspect
        #if os(iOS)
        pantalla.canStartPictureInPictureAutomaticallyFromInline = true
        #endif
        return pantalla
    }

    func updateUIViewController(_ pantalla: AVPlayerViewController, context: Context) {
        pantalla.player = reproductor
        pantalla.showsPlaybackControls = false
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
