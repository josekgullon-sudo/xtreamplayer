import type { Metadata } from "next";
import Link from "next/link";
import SiteHeader from "@/components/SiteHeader";
import SiteFooter from "@/components/SiteFooter";
import { CONTACTO_PRIVACIDAD, RESPONSABLE_NOMBRE } from "@/lib/site";

export const metadata: Metadata = {
  title: "Política de privacidad",
  description: "Cómo trata TOTALplayer tus datos: modo invitado local, cuentas opcionales y cookies.",
  alternates: { canonical: "/legal/privacidad" },
};

export default function PrivacyPage() {
  return (
    <>
      <SiteHeader />
      <main className="prose">
        <h1>Política de privacidad</h1>
        <p>Última actualización: enero de 2027</p>
        <p>
          El responsable del tratamiento es {RESPONSABLE_NOMBRE}, que opera TOTALplayer. Más
          contexto en <Link href="/sobre">Sobre TOTALplayer</Link>.
        </p>

        <h2>1. Modo invitado</h2>
        <p>
          Si usas TOTALplayer sin cuenta, tus listas, credenciales IPTV, favoritos e historial se guardan
          únicamente en el almacenamiento local de tu navegador. No se almacenan en nuestros servidores. Las
          peticiones de datos (categorías, canales, EPG) transitan por nuestro servidor solo para evitar
          restricciones CORS del navegador y no se registran de forma asociada a tu identidad.
        </p>

        <h2>2. Cuentas</h2>
        <p>
          Si creas una cuenta, guardamos tu email, un hash seguro de tu contraseña (bcrypt) y las listas que decidas
          sincronizar (nombre, URL y credenciales del proveedor que tú introduces). Usamos estos datos únicamente
          para prestarte el servicio. Puedes solicitar la eliminación completa en cualquier momento.
        </p>

        <h2>3. Cookies</h2>
        <p>
          Usamos una cookie técnica de sesión (imprescindible para mantenerte conectado). Google Analytics 4 mide
          las visitas de la web pública en totalplayer.app con cookies propias de Google, conforme a su política.
          Esa medida no se carga en copias locales, de prueba ni de desarrollo. Si activamos
          publicidad de Google AdSense, Google puede instalar también cookies de publicidad; te lo indicaremos
          mediante el aviso de consentimiento correspondiente.
        </p>

        <h2>4. Terceros</h2>
        <p>
          No vendemos tus datos. Los únicos terceros implicados son: tu proveedor IPTV (al que se conecta el
          reproductor por orden tuya), Google Analytics 4 para medir las visitas y, en su caso, la publicidad que
          se anuncie en esta política.
        </p>

        <h2>5. Tus derechos</h2>
        <p>
          Puedes ejercer tus derechos de acceso, rectificación y supresión escribiendo a {CONTACTO_PRIVACIDAD}.
        </p>
      </main>
      <SiteFooter />
    </>
  );
}
