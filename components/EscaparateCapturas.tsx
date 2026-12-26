"use client";

import { useEffect, useId, useState } from "react";

/**
 * El escaparate de la home: capturas reales de TotalPlayer, no un dibujo.
 *
 * La maqueta de HTML parecía un boceto —rectángulos de color y tres líneas
 * de texto— y en el móvil se leía como una web a medio hacer. Estas
 * imágenes salen de la aplicación de verdad, con un catálogo inventado.
 * El selector cambia de pantalla sin recargar: quien entra quiere ver
 * cómo se ve, no leer otra promesa.
 */

type Vista = "inicio" | "directo" | "movil" | "reproductor";

const VISTAS: { id: Vista; escritorio: string; movil: string; src: string; alt: string; telefono?: boolean }[] = [
  {
    id: "inicio",
    escritorio: "Inicio",
    movil: "TV y Web",
    src: "/capturas/inicio-web.webp",
    alt: "Pantalla de inicio de TOTALplayer con el destacado, seguir viendo y carátulas",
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
  const [vista, setVista] = useState<Vista>("inicio");
  const [estrecho, setEstrecho] = useState(false);
  const panelId = useId();

  useEffect(() => {
    const mq = window.matchMedia("(max-width: 760px)");
    const mirar = () => {
      setEstrecho(mq.matches);
      if (mq.matches) setVista((v) => (v === "inicio" ? "movil" : v));
    };
    mirar();
    mq.addEventListener("change", mirar);
    return () => mq.removeEventListener("change", mirar);
  }, []);

  const actual = VISTAS.find((v) => v.id === vista) || VISTAS[0];
  const enMovil = Boolean(actual.telefono);
  const visibles = estrecho ? VISTAS.filter((v) => v.id !== "reproductor") : VISTAS;

  const mover = (delta: number) => {
    const i = visibles.findIndex((v) => v.id === vista);
    const siguiente = visibles[(i + delta + visibles.length) % visibles.length];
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
        {visibles.map((v) => (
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
              <img
                src={actual.src}
                alt={actual.alt}
                width={1440}
                height={900}
                fetchPriority={vista === "inicio" ? "high" : undefined}
              />
            </figure>
            {vista === "inicio" && (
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
