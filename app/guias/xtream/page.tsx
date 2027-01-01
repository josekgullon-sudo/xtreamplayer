import type { Metadata } from "next";
import Link from "next/link";
import GuiaPublica from "@/components/GuiaPublica";

export const metadata: Metadata = {
  title: "Cómo configurar Xtream Codes en el reproductor",
  description:
    "Conecta tu acceso Xtream Codes en TOTALplayer: servidor, usuario y contraseña, o pega la URL get.php. Guía, cine y series salen de tu proveedor. No incluye contenido.",
  alternates: { canonical: "/guias/xtream" },
};

export default function GuiaXtreamPage() {
  return (
    <GuiaPublica
      ruta="/guias/xtream"
      publicada="2026-12-27"
      modificada="2027-01-01"
      titulo="Cómo configurar Xtream Codes"
      entradilla="Xtream pide tres datos: la dirección del servidor, tu usuario y tu contraseña. Con eso el reproductor carga directo, cine, series y la guía que mande tu proveedor."
      captura={{
        src: "/capturas/reproductor.webp",
        alt: "Reproductor de TOTALplayer con la película en marcha y los mandos",
        width: 1440,
        height: 900,
      }}
      pasos={[
        {
          titulo: "Reúne los tres datos",
          texto:
            "El servidor suele ir con puerto, del estilo http://servidor.ejemplo:8080. El usuario y la contraseña son los de tu línea, no los de una cuenta de TOTALplayer. Si te dieron una URL get.php completa, puedes pegarla tal cual.",
        },
        {
          titulo: "Abre el reproductor y pulsa «Añadir lista»",
          texto:
            "Entra en totalplayer.app/player. En el cuadro, deja marcada la pestaña Xtream Codes. El nombre de la lista es opcional: sirve para distinguirla si luego añades otra.",
        },
        {
          titulo: "Pega el servidor, o la URL get.php",
          texto:
            "Si pegas una URL get.php con usuario y contraseña, el formulario rellena los tres campos solo. Si no, escribe servidor, usuario y contraseña a mano.",
        },
        {
          titulo: "Pulsa «Añadir y reproducir»",
          texto:
            "El reproductor comprueba el acceso contra el servidor. Si el usuario no es válido o la cuenta no está activa, lo dice en ese momento y no guarda una lista a medias.",
        },
        {
          titulo: "Elige si se queda en este navegador o en tu cuenta",
          texto:
            "Como invitado, las credenciales viven en el almacenamiento local de este navegador. Con una cuenta gratuita puedes sincronizar la lista y abrirla en otro aparato.",
        },
      ]}
      faqs={[
        {
          q: "Dice que el usuario o la contraseña no son correctos",
          a: "Cópialos de nuevo, sin espacios. Distingue mayúsculas. Si tu proveedor acaba de cambiar la clave, la anterior deja de valer aunque el servidor siga respondiendo.",
        },
        {
          q: "No sé la URL del servidor",
          a: "Pídesela a quien te dio el acceso. TOTALplayer no publica servidores ni listas. Si eres cliente de un proveedor que usa este reproductor, no hace falta el servidor: entra en /acceso con tu usuario.",
        },
        {
          q: "¿La dirección del servidor se ve en el navegador?",
          a: "En el modo de cliente de un proveedor, no: la resuelve nuestro servidor. Si tú pegas tu propio Xtream en el reproductor web, esa lista es tuya y se usa para conectar cuando tú lo pides.",
        },
      ]}
      relacionados={[
        { href: "/guias/lista-m3u", texto: "Si lo que tienes es una lista M3U" },
        { href: "/player", texto: "Abrir el reproductor" },
        { href: "/acceso", texto: "Entrar con el acceso de un proveedor" },
        { href: "/faq", texto: "Preguntas frecuentes" },
      ]}
    >
      <p className="guia-nota">
        Esta guía no sirve para inventar un acceso. Sin una línea activa de tu proveedor, el
        reproductor no tiene nada que mostrar. <Link href="/funciones">Qué hace el reproductor</Link>.
      </p>
    </GuiaPublica>
  );
}
