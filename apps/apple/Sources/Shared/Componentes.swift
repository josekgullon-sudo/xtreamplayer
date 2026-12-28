import SwiftUI
import UIKit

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
    var icono: String = ""
    var accion: () -> Void

    var body: some View {
        Button(action: accion) {
            HStack(spacing: 6) {
                if !icono.isEmpty {
                    Image(systemName: icono)
                        .font(.caption.weight(.semibold))
                }
                Text(titulo)
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(1)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 9)
            .background(activo ? Tema.carmesi : Tema.elevado2)
            .foregroundStyle(activo ? Color.white : Tema.texto)
            .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }
}

/// Fila de carpetas con margen real a los dos lados. Sin este margen, el
/// primer chip se corta contra el borde y solo se lee el «0» del contador.
struct FilaCategorias: View {
    let categorias: [Categoria]
    @Binding var categoria: String

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ChipCategoria(titulo: String(localized: "catalogo.todo"), activo: categoria.isEmpty) {
                    categoria = ""
                }
                ForEach(categorias) { cat in
                    ChipCategoria(
                        titulo: "\(cat.nombre) · \(cat.cuantos)",
                        activo: categoria == cat.id,
                        icono: Tema.iconoCategoria(cat.nombre)
                    ) {
                        categoria = cat.id
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 2)
        }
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
    /// En el héroe y en la cabecera de ficha el título ya va encima. Si la
    /// reserva también lo pinta, en la vista previa —sin carátula— se leen
    /// dos veces y el icono atraviesa la sinopsis.
    var muestraLeyenda: Bool = true

    var body: some View {
        ZStack {
            ReservaArte(titulo: titulo, simbolo: simbolo, muestraLeyenda: muestraLeyenda)
            if let local = ImagenLocal.cargar(url) {
                imagenLlena(Image(uiImage: local))
            } else if let destino = URL(string: url), !url.isEmpty {
                AsyncImage(url: destino) { fase in
                    switch fase {
                    case .success(let imagen):
                        imagenLlena(imagen)
                    default:
                        Color.clear
                    }
                }
            }
        }
    }

    /// Sin este marco, un PNG de 960 puntos ensancha la ficha y el título
    /// queda centrado fuera de pantalla: en la revisión se leía «de hierro».
    private func imagenLlena(_ imagen: Image) -> some View {
        imagen
            .resizable()
            .aspectRatio(contentMode: relleno ? .fill : .fit)
            .frame(minWidth: 0, maxWidth: .infinity, minHeight: 0, maxHeight: .infinity)
            .clipped()
    }
}

/// Cuando el proveedor no manda carátula, el hueco sigue diciendo qué es.
/// Un rectángulo gris con un icono no se distingue de otro.
struct ReservaArte: View {
    let titulo: String
    var simbolo: String = "film"
    var muestraLeyenda: Bool = true

    var body: some View {
        ZStack(alignment: .bottomLeading) {
            LinearGradient(
                colors: colores,
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            if muestraLeyenda {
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

/// El logo va solo, sobre un fondo oscuro siempre igual. El nombre de
/// reserva y el icono de tele no pueden quedar debajo del PNG: en la
/// compilación 13 se veían los dos a la vez, encima de un color distinto
/// por canal.
struct LogoCanal: View {
    let url: String
    let nombre: String

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Tema.elevado2)
            if let local = ImagenLocal.cargar(url) {
                Image(uiImage: local)
                    .resizable()
                    .scaledToFit()
                    .padding(12)
            } else if let destino = URL(string: url), !url.isEmpty {
                AsyncImage(url: destino) { fase in
                    switch fase {
                    case .success(let imagen):
                        imagen
                            .resizable()
                            .scaledToFit()
                            .padding(12)
                    case .failure:
                        reserva
                    default:
                        ProgressView().tint(Tema.textoDim)
                    }
                }
            } else {
                reserva
            }
        }
    }

    /// El nombre ya va debajo de la tarjeta. Si se pinta también aquí,
    /// Directo y Buscar lo leen dos veces cuando el canal no trae logo.
    private var reserva: some View {
        Image(systemName: "tv")
            .font(.title2)
            .foregroundStyle(Tema.textoDim)
            .accessibilityLabel(nombre)
    }
}

/// PNG del bundle de la vista previa. `AsyncImage` a veces no abre un
/// `file://` a tiempo y la portada se queda sin las filas de escaparate.
enum ImagenLocal {
    static func cargar(_ url: String) -> UIImage? {
        guard url.hasPrefix("file:"), let destino = URL(string: url) else { return nil }
        return UIImage(contentsOfFile: destino.path)
    }
}

struct TarjetaCanal: View {
    let canal: Canal
    var favorito: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ZStack(alignment: .topTrailing) {
                LogoCanal(url: canal.logo, nombre: canal.nombre)
                    .frame(maxWidth: .infinity)
                    .frame(height: lado)
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .stroke(Tema.borde, lineWidth: 1)
                    )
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

/// Pastillas que pasan a la línea siguiente cuando no caben. Un
/// `ScrollView` horizontal las cortaba en el borde de la ficha.
struct FlujoPastillas: Layout {
    var espacio: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        colocar(en: proposal.width ?? 0, subviews: subviews).tamano
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let plano = colocar(en: bounds.width, subviews: subviews)
        for (indice, sub) in subviews.enumerated() {
            sub.place(
                at: CGPoint(x: bounds.minX + plano.origenes[indice].x, y: bounds.minY + plano.origenes[indice].y),
                proposal: ProposedViewSize(plano.tamanos[indice])
            )
        }
    }

    private func colocar(en ancho: CGFloat, subviews: Subviews) -> (tamano: CGSize, origenes: [CGPoint], tamanos: [CGSize]) {
        var origenes: [CGPoint] = []
        var tamanos: [CGSize] = []
        var x: CGFloat = 0
        var y: CGFloat = 0
        var fila: CGFloat = 0
        var usado: CGFloat = 0
        for sub in subviews {
            let tam = sub.sizeThatFits(.unspecified)
            if x > 0, ancho > 0, x + tam.width > ancho {
                y += fila + espacio
                x = 0
                fila = 0
            }
            origenes.append(CGPoint(x: x, y: y))
            tamanos.append(tam)
            x += tam.width + espacio
            fila = max(fila, tam.height)
            usado = max(usado, x - espacio)
        }
        let anchoFinal = ancho > 0 ? ancho : usado
        return (CGSize(width: anchoFinal, height: y + fila), origenes, tamanos)
    }
}

struct TarjetaTitulo: View {
    let titulo: Titulo
    var favorito: Bool = false
    var puesto: Int = 0

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ZStack(alignment: .topLeading) {
                ArteRemoto(
                    url: titulo.cartel,
                    titulo: titulo.nombre,
                    simbolo: titulo.clase == .serie ? "play.rectangle.on.rectangle" : "film",
                    muestraLeyenda: false
                )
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
                if puesto > 0 {
                    Text("\(puesto)")
                        .font(.system(size: 42, weight: .heavy))
                        .foregroundStyle(.white)
                        .shadow(color: .black.opacity(0.8), radius: 2, y: 1)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
                        .padding(.leading, 6)
                        .padding(.bottom, 2)
                }
            }
            // Sin reservar las dos líneas, «Las horas quietas» bajaba y
            // «Barrio Norte» quedaba más arriba: los títulos similares
            // no compartían la misma base.
            Text(titulo.nombre)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Tema.texto)
                .lineLimit(2, reservesSpace: true)
                .frame(maxWidth: .infinity, alignment: .topLeading)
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
