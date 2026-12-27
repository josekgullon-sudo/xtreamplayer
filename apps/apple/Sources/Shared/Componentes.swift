import SwiftUI

struct FondoApp: ViewModifier {
    func body(content: Content) -> some View {
        content
            .background(Tema.fondo.ignoresSafeArea())
            .foregroundStyle(Tema.texto)
    }
}

extension View {
    func fondoApp() -> some View { modifier(FondoApp()) }
}

struct BotonMarca: ButtonStyle {
    var secundario = false
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 15)
            .background(secundario ? Tema.elevado2 : Tema.carmesi)
            .foregroundStyle(.white)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay {
                if secundario {
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .stroke(Tema.borde, lineWidth: 1)
                }
            }
            .opacity(configuration.isPressed ? 0.82 : 1)
    }
}

struct ChipCategoria: View {
    let titulo: String
    var activo: Bool
    var accion: () -> Void

    var body: some View {
        Button(action: accion) {
            Text(titulo)
                .font(.subheadline.weight(.semibold))
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(activo ? Tema.carmesi : Tema.elevado2)
                .foregroundStyle(activo ? Color.white : Tema.texto)
                .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }
}

struct EstadoVacio: View {
    let icono: String
    let titulo: String
    let texto: String

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: icono)
                .font(.system(size: 36, weight: .semibold))
                .foregroundStyle(Tema.carmesiVivo)
            Text(titulo).font(.title3.weight(.semibold))
            Text(texto)
                .font(.subheadline)
                .foregroundStyle(Tema.textoDim)
                .multilineTextAlignment(.center)
        }
        .padding(28)
        .frame(maxWidth: .infinity)
    }
}

struct CargaCatalogo: View {
    let etapa: String

    var body: some View {
        VStack(spacing: 16) {
            ProgressView()
                .tint(Tema.carmesi)
                .scaleEffect(1.2)
            Text(etapa.isEmpty ? "Preparando el catálogo…" : etapa)
                .font(.headline)
            Text("Las listas grandes tardan un poco. No cierres la aplicación.")
                .font(.footnote)
                .foregroundStyle(Tema.textoDim)
                .multilineTextAlignment(.center)
        }
        .padding(32)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

struct ArteRemoto: View {
    let url: String
    var titulo: String
    var simbolo: String = "film"
    var relleno: Bool = true

    var body: some View {
        ZStack {
            ReservaArte(titulo: titulo, simbolo: simbolo)
            if let destino = URL(string: url), !url.isEmpty {
                AsyncImage(url: destino) { fase in
                    switch fase {
                    case .success(let imagen):
                        imagen.resizable().aspectRatio(contentMode: relleno ? .fill : .fit)
                    default:
                        Color.clear
                    }
                }
            }
        }
    }
}

/// Cuando el proveedor no manda carátula, el hueco sigue diciendo qué es.
/// Un rectángulo gris con un icono no se distingue de otro.
struct ReservaArte: View {
    let titulo: String
    var simbolo: String = "film"

    var body: some View {
        ZStack(alignment: .bottomLeading) {
            LinearGradient(
                colors: colores,
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            Image(systemName: simbolo)
                .font(.title)
                .foregroundStyle(.white.opacity(0.28))
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            Text(titulo)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.white)
                .lineLimit(3)
                .padding(8)
        }
    }

    private var colores: [Color] {
        let suma = titulo.unicodeScalars.reduce(0) { $0 + Int($1.value) }
        let tono = Double(suma % 360) / 360.0
        return [
            Color(hue: tono, saturation: 0.45, brightness: 0.28),
            Color(hue: (tono + 0.08).truncatingRemainder(dividingBy: 1), saturation: 0.55, brightness: 0.16),
        ]
    }
}

struct TarjetaCanal: View {
    let canal: Canal
    var favorito: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ZStack(alignment: .topTrailing) {
                ArteRemoto(url: canal.logo, titulo: canal.nombre, simbolo: "tv", relleno: false)
                    .padding(12)
                    .frame(maxWidth: .infinity)
                    .frame(height: lado)
                    .background(Tema.elevado2)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                if favorito {
                    Image(systemName: "heart.fill")
                        .font(.caption)
                        .foregroundStyle(Tema.carmesiVivo)
                        .padding(8)
                }
            }
            Text(canal.nombre)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Tema.texto)
                .lineLimit(2)
        }
        #if os(tvOS)
        .focusable()
        #endif
    }

    private var lado: CGFloat {
        #if os(tvOS)
        140
        #else
        92
        #endif
    }
}

struct TarjetaTitulo: View {
    let titulo: Titulo
    var favorito: Bool = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ZStack(alignment: .topLeading) {
                ArteRemoto(url: titulo.cartel, titulo: titulo.nombre, simbolo: titulo.clase == .serie ? "play.rectangle.on.rectangle" : "film")
                    .frame(height: alto)
                    .frame(maxWidth: .infinity)
                    .clipped()
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                if favorito {
                    Image(systemName: "heart.fill")
                        .font(.caption)
                        .foregroundStyle(.white)
                        .padding(6)
                        .background(Tema.carmesi)
                        .clipShape(Circle())
                        .padding(8)
                }
                if !titulo.nota.isEmpty {
                    Text(titulo.nota)
                        .font(.caption2.weight(.bold))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 3)
                        .background(.black.opacity(0.65))
                        .clipShape(Capsule())
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
                        .padding(8)
                }
            }
            Text(titulo.nombre)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Tema.texto)
                .lineLimit(2)
        }
        #if os(tvOS)
        .focusable()
        #endif
    }

    private var alto: CGFloat {
        #if os(tvOS)
        320
        #else
        188
        #endif
    }
}

struct FilaHorizontal<Item: Identifiable, Contenido: View>: View {
    let titulo: String
    let items: [Item]
    @ViewBuilder var contenido: (Item) -> Contenido

    var body: some View {
        if !items.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                Text(titulo)
                    .font(.title3.weight(.bold))
                    .padding(.horizontal, 20)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(alignment: .top, spacing: 12) {
                        ForEach(items) { item in
                            contenido(item)
                        }
                    }
                    .padding(.horizontal, 20)
                }
            }
        }
    }
}

#if os(iOS)
enum PestanaApp: String, CaseIterable, Identifiable {
    case inicio, directo, cine, series, buscar
    var id: String { rawValue }

    var titulo: String {
        switch self {
        case .inicio: return String(localized: "pestana.inicio")
        case .directo: return String(localized: "pestana.directo")
        case .cine: return String(localized: "pestana.cine")
        case .series: return String(localized: "pestana.series")
        case .buscar: return String(localized: "pestana.buscar")
        }
    }

    var icono: String {
        switch self {
        case .inicio: return "house.fill"
        case .directo: return "tv.fill"
        case .cine: return "film.fill"
        case .series: return "play.rectangle.on.rectangle.fill"
        case .buscar: return "magnifyingglass"
        }
    }
}

struct CapsulaPestanas: View {
    @Binding var pestana: PestanaApp

    var body: some View {
        HStack(spacing: 0) {
            ForEach(PestanaApp.allCases) { cual in
                Button {
                    pestana = cual
                } label: {
                    VStack(spacing: 4) {
                        Image(systemName: cual.icono)
                            .font(.system(size: 16, weight: .semibold))
                            .frame(width: 36, height: 28)
                            .background(pestana == cual ? Tema.carmesi : Color.clear)
                            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                        Text(cual.titulo)
                            .font(.caption2.weight(.semibold))
                    }
                    .foregroundStyle(pestana == cual ? Tema.carmesiVivo : Tema.textoDim)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(cual.titulo)
            }
        }
        .padding(.horizontal, 8)
        .background(.ultraThinMaterial)
        .clipShape(Capsule())
        .overlay(Capsule().stroke(Tema.borde, lineWidth: 1))
        .padding(.horizontal, 16)
        .padding(.bottom, 8)
    }
}
#endif
