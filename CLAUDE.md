# TOTALplayer — cómo se trabaja aquí

Léete esto antes de tocar nada. Es corto y te ahorra los tres errores que ya
se han cometido en este repositorio.

## Qué es esto

Una plataforma de IPTV con **cuatro caras y un solo cerebro**. El cerebro es
el servidor de Next.js: resuelve la lista del cliente, firma los enlaces de
vídeo y guarda las cuentas. Las caras son:

| Cara | Dónde vive | Quién la usa |
| --- | --- | --- |
| La web pública y el reproductor | `app/`, `components/player/` | El cliente final, en navegador y dentro del APK del móvil |
| La aplicación de televisión | `components/tv/TvApp.tsx` (`/tv`) | Lo que empaquetan Samsung (`apps/tizen`), LG (`apps/webos`) y Windows (`apps/escritorio`) |
| La nativa de Android | `apps/androidtv-nativo/` | Fire TV, Android TV y el móvil. Java + ExoPlayer, pantallas propias |
| Los paneles | `app/panel/` (proveedor) y `app/admin/` (nosotros) | Quien vende el servicio y quien lo administra |

El negocio es **B2B**: un proveedor de IPTV da de alta a sus clientes en el
panel y les entrega un usuario y una contraseña. El cliente no sabe —ni tiene
por qué— cuál es el servidor Xtream de su proveedor: lo resuelve el servidor
en cada petición desde la galleta de sesión (`lib/origen.ts`). **Esa es la
regla de seguridad que no se cruza**: la línea del proveedor no baja nunca al
aparato del cliente.

## Las cinco reglas

1. **Todo en español.** El código, los comentarios, los mensajes de commit,
   los informes y lo que se le dice al usuario. Sin excepciones.

2. **Nada está hecho hasta que `bash qa/todo.sh` está en verde.** Son 44
   suites y unos siete minutos. No vale «he tocado poco»: la mitad de los
   fallos que cazan son de pantallas que nadie creía estar tocando.

3. **Los comentarios cuentan por qué, no qué.** Mira cualquier fichero: se
   explica el fallo que había, por qué la solución es esa y qué pasa si
   alguien la deshace. Un comentario que repite lo que dice la línea de abajo
   sobra. Este estilo es deliberado y se mantiene.

4. **Las decisiones de producto se cuentan, no se toman a escondidas.** Si
   algo cambia lo que ve o puede hacer el cliente, va en el mensaje del commit
   y se le dice al usuario en el resumen.

5. **Una prueba por cada cosa que se arregla.** Si un fallo pasó sin que nadie
   se enterara, es que no había quien lo mirara: se añade la comprobación en
   la suite que toque, o una suite nueva en `qa/` registrada en `qa/todo.sh`.

## Ramas y despliegue

- **`claude/rediseno-punto-1-ehxhe4`** — donde se desarrolla.
- **`claude/xtream-m3u-web-player-pnl9pn`** — **la que despliega Railway**
  (ver `DEPLOY.md`). Se mantiene idéntica a la anterior: en cuanto las pruebas
  están en verde y el commit está hecho, se empuja a las dos.

  ```bash
  git push -u origin claude/rediseno-punto-1-ehxhe4
  git push origin HEAD:refs/heads/claude/xtream-m3u-web-player-pnl9pn
  ```

- **`main` está abandonada**, unos cincuenta commits por detrás. No se trabaja
  sobre ella y no se fusiona nada sin que el usuario lo pida.

No se abre un *pull request* salvo que el usuario lo pida expresamente.

## Cómo se levanta y se prueba

```bash
npm install
bash qa/todo.sh            # las 44 suites, de una vez (unos 7 min)
bash qa/todo.sh e2e movil  # solo esas
bash qa/en-pie.sh          # levanta el escenario y se va, para mirar una pantalla
bash qa/en-pie.sh --rapido # igual, sin volver a compilar
```

`qa/todo.sh` levanta ocho servidores simulados (un panel Xtream de mentira,
TMDB, correo, webhooks…), siembra los datos, arranca dos copias de la
aplicación —una en `:3101` y otra en `:3102` para el dominio único— y lanza
las suites de Playwright. Sale con código 1 si falla alguna.

Dos cosas que conviene saber antes de perder una hora:

- El Chromium de Playwright **no trae códecs propietarios**, así que el
  directo de Xtream (MPEG-TS) no se puede reproducir en las pruebas. Lo que se
  comprueba es la forma de la pantalla, no la imagen.
- Los procesos en segundo plano heredan la salida: lanza siempre
  `bash qa/todo.sh > /tmp/qa.log 2>&1 < /dev/null` o se queda colgado al
  pasarlo por una tubería.

## La nativa de Android

**Aquí no hay emulador ni SDK de Android.** Lo único que se puede comprobar
sin empujar es:

```bash
python3 apps/androidtv-nativo/comprobar.py   # XML roto, recursos que no existen, R.id que falta
python3 qa/layouts-cuadran.py                # que tele y teléfono declaren lo mismo
```

El compilador de verdad es el de GitHub (`.github/workflows/apps-android.yml`,
unos dos minutos). Un `R.id` que solo está en una de las dos variantes de
layout **compila igual y revienta solo en uno de los dos aparatos**: por eso
existen esos dos guiones, y por eso se ejecutan siempre.

Cada cambio que toque `apps/` publica los tres APK solos en la *release*
`apk-pruebas`. El de Fire TV y móvil es `totalplayer-tele-nativo.apk`:

- `https://totalplayer.app/apk/tv` (atajo corto, pensado para teclearlo en
  Downloader con el mando — depende de que la web esté en pie)
- `https://github.com/josekgullon-sudo/xtreamplayer/releases/tag/apk-pruebas`

Al tocar la nativa, **sube la versión** en
`apps/androidtv-nativo/app/build.gradle` (`versionCode` y `versionName`): la
aplicación no se actualiza sola y el número en pantalla es lo único que dice
si lo que se está mirando es lo último.

## Dónde está cada cosa

```
app/                 Rutas de Next.js (App Router). app/api/ son las rutas de servidor
components/player/   El reproductor web: PlayerApp, VideoPlayer, SectionGate, Ajustes
components/tv/       TvApp: la aplicación de televisión (Samsung, LG, Windows)
components/provider/ El panel del proveedor
lib/                 El cerebro: origen, vale, provider, profiles, vistos, db, schema
apps/                Las cajas de cada tienda. Ver apps/README.md
qa/                  Las pruebas y los servidores simulados
docs/REDISEÑO.md     El plan de nueve puntos del rediseño y por dónde va
DEPLOY.md            Cómo se despliega y cómo se publica en las tiendas
docs/TRASPASO.md     Por dónde se quedó la última sesión
```

Cuatro piezas del cerebro que conviene conocer antes de tocar nada:

- **`lib/origen.ts`** — de dónde sale la lista de quien está pidiendo. Cliente
  de proveedor, cuenta propia o televisor emparejado por MAC.
- **`lib/vale.ts`** — los enlaces de vídeo van cifrados (AES-256-GCM) y atados
  al dueño de la sesión. Nunca se devuelve una dirección en claro.
- **`lib/schema.mjs`** — el esquema de SQLite. Es una **plantilla de
  JavaScript**: una tilde invertida dentro de un comentario SQL rompe el
  fichero entero.
- **`lib/provider.ts`** — clientes, cupo de aparatos y dominios del proveedor.

## Lo que no se hace

- No se escribe nada en inglés, ni siquiera un nombre de variable nuevo.
- No se fusiona a `main` ni se abre un *pull request* sin que lo pidan.
- No se da por buena una pantalla de la nativa «porque compila»: compilar no
  es verla.
- No se quita una prueba para que deje de fallar.
- No se mete la línea del proveedor (servidor, usuario, contraseña) en nada
  que baje al navegador o al aparato.
