/**
 * Envoltorio de las páginas públicas.
 *
 * Antes escondía el bloque a opacidad cero hasta que el scroll lo traía a
 * pantalla. En una captura de página completa —y al bajar de golpe— el
 * observador no llegaba a dispararse y quedaban huecos negros donde
 * estaban las tarjetas. El contenido tiene que leerse desde el primer
 * pintado: una animación de adorno no puede ser la condición para verlo.
 *
 * Se deja el componente para no reescribir cada página que lo usa; ahora
 * solo pinta a sus hijos, sin esperar a nadie.
 */
export default function Aparece({
  children,
  retraso: _retraso = 0,
  desde: _desde = "abajo",
  className = "",
  etiqueta: Etiqueta = "div",
}: {
  children: React.ReactNode;
  retraso?: number;
  desde?: "abajo" | "lado" | "escala";
  className?: string;
  etiqueta?: "div" | "section" | "li" | "span";
}) {
  return <Etiqueta className={className}>{children}</Etiqueta>;
}
