# Revisión de App Store

TOTALplayer es un reproductor multimedia neutro. No incluye contenido.
Esta lista es lo que hay que tener marcado antes de pulsar «Enviar a revisión».

## App Store Connect

- [ ] Nombre: TOTALplayer
- [ ] Bundle iOS: `app.totalplayer.ios`
- [ ] Bundle tvOS: `app.totalplayer.tvos`
- [ ] Categoría: Entretenimiento, o Utilidades si Entretenimiento pide derechos de emisión
- [ ] Precio: gratis. Sin compras dentro de la app
- [ ] Política de privacidad: `https://totalplayer.app/legal/privacidad`
- [ ] Privacidad de la app: no se usa para tracking. La cuenta, si la hay, es el usuario que da el proveedor
- [ ] `PrivacyInfo.xcprivacy` incluido, sin tracking, UserDefaults solo para preferencias
- [ ] Capturas hechas con un catálogo de demostración inventado, nunca con canales reales
- [ ] Clasificación por edad: el revisor tiene que poder entrar sin contenido adulto precargado
- [ ] En la ficha, la frase de que no incluye canales, en la descripción larga
- [ ] Ningún enlace a precios, planes ni pago web dentro de la app (norma 3.1.1)
- [ ] Cuenta de prueba para el revisor, con una lista de demostración legal, escrita en las notas
- [ ] Contacto de revisión con un correo que se lea

## Notas para el revisor (español)

```
TOTALplayer es un reproductor multimedia genérico, comparable a VLC.
No incluye, proporciona ni vende canales, películas, series ni listas.

La app arranca vacía. El revisor puede:
1. Pulsar «Añadir mi lista» y pegar una lista M3U o los datos Xtream
   de la cuenta de demostración que indicamos abajo.
2. O pulsar «Entrar con mi acceso» con el usuario y la contraseña de prueba.
3. En Apple TV, la pantalla muestra un código de seis letras. Ese código
   se escribe en https://totalplayer.app después de entrar con la misma
   cuenta de prueba.

Cuenta de demostración (solo para la revisión):
Usuario: [rellenar antes de enviar]
Contraseña: [rellenar antes de enviar]
La lista de esa cuenta contiene únicamente material de demostración
con derechos, sin canales comerciales.

No hay compras dentro de la app ni enlaces a páginas de pago.
```

## App Review Notes (English)

```
TOTALplayer is a neutral media player, comparable to VLC.
It does not include, provide, or sell any channels, movies, series, or playlists.
The app ships with no preloaded content.

The reviewer can:
1. Tap “Add my playlist” and enter the demo M3U URL or Xtream details below.
2. Or tap “Sign in with my access” with the demo username and password.
3. On Apple TV, the screen shows a six-letter code. Enter that code at
   https://totalplayer.app after signing in with the same demo account.

Demo account (App Review only):
Username: [fill in before submitting]
Password: [fill in before submitting]
This account’s playlist contains only rights-cleared demo material,
with no commercial channels.

There are no in-app purchases and no links to web payment or pricing pages.
```

## Lo que no se puede meter

- Listas M3U, logotipos de cadenas o URLs de emisión dentro del binario.
- Un botón «Ver planes» o cualquier precio.
- Capturas con canales de televisión reales.
- La línea del proveedor (servidor, usuario y contraseña) guardada en el
  aparato cuando el cliente entra con el acceso que le dieron: esa línea
  se queda en el servidor.
