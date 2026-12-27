"use client";

import { useEffect, useId, useRef, useState } from "react";

/**
 * El escaparate de la home: la aplicación de verdad, no un dibujo.
 *
 * La maqueta de HTML parecía un boceto, y una captura quieta no enseñaba
 * que el reproductor se usa. El primer plano es un vídeo de TotalPlayer
 * navegando —catálogo, directo y película— y las otras pestañas siguen
 * siendo las pantallas fijas, para quien quiera mirarlas con calma.
 */

type Vista = "demo" | "directo" | "movil" | "reproductor";

const VISTAS: {
  id: Vista;
  escritorio: string;
  movil: string;
  src: string;
  alt: string;
  telefono?: boolean;
  video?: boolean;
}[] = [
  {
    id: "demo",
    escritorio: "Demo en vídeo",
    movil: "Demo",
    src: "/capturas/inicio-web.webp",
    alt: "TotalPlayer en marcha: catálogo, televisión en directo y reproductor",
    video: true,
  },
  {
    id: "directo",
    escritorio: "TV en directo",
    movil: "En directo",
    src: "/capturas/directo-web.webp",
    alt: "TV en directo de TOTALplayer con categorías, canales, guía y el canal en emisión",
  },
  {
    id: "movil",
    escritorio: "Móvil",
    movil: "Móvil",
    src: "/capturas/movil-inicio.webp",
    alt: "TOTALplayer en el móvil con el catálogo y la navegación inferior",
    telefono: true,
  },
  {
    id: "reproductor",
    escritorio: "Reproductor",
    movil: "Reproductor",
    src: "/capturas/reproductor.webp",
    alt: "Reproductor de TOTALplayer con la película en marcha y los mandos",
  },
];

export default function EscaparateCapturas() {
  const [vista, setVista] = useState<Vista>("demo");
  const [estrecho, setEstrecho] = useState(false);
  const [quieto, setQuieto] = useState(false);
  const video = useRef<HTMLVideoElement>(null);
  const panelId = useId();

  useEffect(() => {
    const ancho = window.matchMedia("(max-width: 760px)");
    const movimiento = window.matchMedia("(prefers-reduced-motion: reduce)");
    const mirarAncho = () => setEstrecho(ancho.matches);
    const mirarMovimiento = () => setQuieto(movimiento.matches);
    mirarAncho();
    mirarMovimiento();
    ancho.addEventListener("change", mirarAncho);
    movimiento.addEventListener("change", mirarMovimiento);
    return () => {
      ancho.removeEventListener("change", mirarAncho);
      movimiento.removeEventListener("change", mirarMovimiento);
    };
  }, []);

  /*
   * Con movimiento reducido el vídeo no arranca solo: se queda el cartel
   * de la portada. Y al salir de la pestaña se pausa, para que no siga
   * gastando batería detrás de una captura que ya no se ve.
   */
  useEffect(() => {
    const nodo = video.current;
    if (!nodo) return;
    if (vista !== "demo" || quieto) {
      nodo.pause();
      return;
    }
    nodo.play().catch(() => {
      /* El navegador puede negar el autoplay; el cartel sigue a la vista. */
    });
  }, [vista, quieto]);

  const actual = VISTAS.find((v) => v.id === vista) || VISTAS[0];
  const enMovil = Boolean(actual.telefono);
  const enVideo = Boolean(actual.video);

  const mover = (delta: number) => {
    const i = VISTAS.findIndex((v) => v.id === vista);
    const siguiente = VISTAS[(i + delta + VISTAS.length) % VISTAS.length];
    setVista(siguiente.id);
  };

  return (
    <div className="escaparate">
      <div
        className="escaparate-tabs"
        role="tablist"
        aria-label="Pantallas de TOTALplayer"
        onKeyDown={(e) => {
          if (e.key === "ArrowRight") {
            e.preventDefault();
            mover(1);
          } else if (e.key === "ArrowLeft") {
            e.preventDefault();
            mover(-1);
          }
        }}
      >
        {VISTAS.map((v) => (
          <button
            key={v.id}
            type="button"
            role="tab"
            id={`${panelId}-${v.id}`}
            aria-controls={panelId}
            aria-selected={vista === v.id}
            tabIndex={vista === v.id ? 0 : -1}
            className={`escaparate-tab ${vista === v.id ? "activa" : ""}`}
            onClick={() => setVista(v.id)}
          >
            {estrecho ? v.movil : v.escritorio}
          </button>
        ))}
      </div>

      <div
        className={`escaparate-escena ${enMovil ? "es-movil" : ""}`}
        role="tabpanel"
        id={panelId}
        aria-labelledby={`${panelId}-${actual.id}`}
      >
        {enMovil ? (
          <figure className="escaparate-telefono">
            <img
              src={actual.src}
              alt={actual.alt}
              width={390}
              height={844}
              fetchPriority="high"
            />
          </figure>
        ) : (
          <>
            <figure className="escaparate-pantalla">
              {enVideo ? (
                <video
                  ref={video}
                  autoPlay={!quieto}
                  muted
                  loop
                  playsInline
                  poster="/capturas/inicio-web.webp"
                  preload="metadata"
                  width={1440}
                  height={900}
                  aria-label={actual.alt}
                >
                  <source src="/capturas/demo-app.mp4" type="video/mp4" />
                </video>
              ) : (
                <img
                  src={actual.src}
                  alt={actual.alt}
                  width={1440}
                  height={900}
                />
              )}
            </figure>
            {enVideo && (
              <figure className="escaparate-telefono escaparate-telefono-lado">
                <img
                  src="/capturas/movil-inicio.webp"
                  alt="La misma aplicación en el móvil"
                  width={390}
                  height={844}
                />
              </figure>
            )}
          </>
        )}
      </div>
    </div>
  );
}
