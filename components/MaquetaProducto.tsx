/**
 * La maqueta del producto que preside la portada.
 *
 * Está dibujada con HTML y CSS, no es una imagen, y eso es a propósito por
 * tres motivos. Se ve nítida en cualquier pantalla —una captura de 1.400 px
 * en un monitor 4K se ve blanda—; pesa unos kilobytes en vez de medio mega,
 * que en el primer golpe de vista de la portada es justo lo que no se puede
 * gastar; y se adapta sola al móvil, mientras que una captura de escritorio
 * encogida a 360 px no deja leer nada.
 *
 * Las carátulas son inventadas y genéricas, y va escrito debajo: enseñar
 * carteles de películas de verdad en una web que no vende películas es
 * apropiarse de la obra de otro para decorar la nuestra.
 *
 * Tres aparatos, cada uno en su marco y sin montarse encima: tele, navegador
 * y móvil. Encimarlos parecía profundidad y en la foto se leía como un
 * collage roto, con rótulos pisándose.
 */

const CARTELES = [
  { titulo: "Marea alta", de: "#1d4b54", a: "#0a1417" },
  { titulo: "Ciudad norte", de: "#2b3a56", a: "#0c111c" },
  { titulo: "El último tren", de: "#6b3d1f", a: "#190d07" },
  { titulo: "Noche cerrada", de: "#3a2140", a: "#110a14" },
  { titulo: "Los que vuelven", de: "#31402c", a: "#0d120f" },
];

const cartel = (c: { de: string; a: string }) =>
  `linear-gradient(160deg, ${c.de} 0%, ${c.a} 78%), radial-gradient(ellipse 120% 60% at 50% 0%, rgba(255,255,255,0.16), transparent 70%)`;

const CANALES = [
  { n: "01", nombre: "Canal Norte", ahora: "Noche de estreno" },
  { n: "02", nombre: "Sala 24", ahora: "Documental" },
  { n: "03", nombre: "Arena", ahora: "Previa" },
];

export default function MaquetaProducto() {
  return (
    <div className="maqueta" aria-hidden="true">
      <figure className="maqueta-tele">
        <div className="maqueta-tele-cuerpo">
          <aside className="maqueta-carril">
            <span className="maqueta-carril-punto activo" />
            <span className="maqueta-carril-punto" />
            <span className="maqueta-carril-punto" />
            <span className="maqueta-carril-punto" />
            <span className="maqueta-carril-punto" />
          </aside>
          <div className="maqueta-tele-main">
            <div className="maqueta-barra">
              <span className="maqueta-logo">
                TOTAL<b>player</b>
              </span>
              <span className="maqueta-vivo">En directo</span>
            </div>
            <div className="maqueta-banner">
              <div className="maqueta-banner-txt">
                <span className="maqueta-t-grande">El último tren</span>
                <span className="maqueta-t-meta">2024 · Drama · 1 h 52 · 8,1</span>
                <span className="maqueta-boton">Reproducir</span>
              </div>
            </div>
            <div className="maqueta-canales">
              {CANALES.map((c) => (
                <div key={c.n} className="maqueta-canal">
                  <span className="maqueta-canal-n">{c.n}</span>
                  <span>
                    <b>{c.nombre}</b>
                    <small>{c.ahora}</small>
                  </span>
                </div>
              ))}
            </div>
            <div className="maqueta-fila">
              {CARTELES.map((c) => (
                <div key={c.titulo} className="maqueta-cartel" style={{ backgroundImage: cartel(c) }}>
                  <span className="maqueta-cartel-t">{c.titulo}</span>
                </div>
              ))}
            </div>
          </div>
        </div>
        <figcaption className="maqueta-pie-aparato">Tele y escritorio</figcaption>
      </figure>

      <div className="maqueta-abajo">
        <figure className="maqueta-web">
          <div className="maqueta-web-barra">
            <span />
            <span />
            <span />
            <em>totalplayer.app</em>
          </div>
          <div className="maqueta-web-cuerpo">
            <span className="maqueta-web-t">En el navegador</span>
            <div className="maqueta-web-fila">
              {CARTELES.slice(0, 4).map((c) => (
                <div key={c.titulo} className="maqueta-cartel chico" style={{ backgroundImage: cartel(c) }} />
              ))}
            </div>
          </div>
          <figcaption className="maqueta-pie-aparato">Web</figcaption>
        </figure>

        <figure className="maqueta-movil">
          <div className="maqueta-movil-barra">
            <span className="maqueta-logo pequeno">
              TOTAL<b>player</b>
            </span>
          </div>
          <div className="maqueta-movil-rotulo">
            <span className="maqueta-punto" />
            En directo
          </div>
          {CANALES.map((c) => (
            <div key={c.n} className="maqueta-movil-canal">
              <span>{c.n}</span>
              <b>{c.nombre}</b>
            </div>
          ))}
          <div className="maqueta-movil-capsula">
            <i />
            <i />
            <i className="activo" />
            <i />
            <i />
          </div>
          <figcaption className="maqueta-pie-aparato">Móvil</figcaption>
        </figure>
      </div>
    </div>
  );
}
