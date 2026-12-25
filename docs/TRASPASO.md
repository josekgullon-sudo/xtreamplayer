# Por dónde se quedó

Estado a **25 de diciembre de 2026**. El último trabajo es del 6 de
septiembre: commit `695c2e5`, «El inicio de la tele deja de ser una pared de
números». Las dos ramas de trabajo apuntan ahí y el árbol está limpio: no hay
nada a medias ni sin empujar.

Antes de ponerte a programar, lee `CLAUDE.md` en la raíz: son las reglas de la
casa y el mapa de dónde está cada cosa.

---

## 1. Lo primero: la web está caída

`https://totalplayer.app` no sirve la aplicación. Cualquier ruta —la portada,
`/player`, `/api/version`— contesta lo mismo:

```
HTTP/2 404
server: railway-hikari
x-railway-fallback: true

{"status":"error","code":404,"message":"Application not found"}
```

El dominio sigue apuntando a Railway, pero **no hay ninguna aplicación
atendiendo detrás**: el servicio se ha borrado, se ha detenido o se ha quedado
sin plan. No es un fallo del código y no se arregla desde el repositorio: hay
que entrar en Railway y mirar el proyecto. `DEPLOY.md` tiene el procedimiento
completo, incluido **el paso que más duele olvidar**: el volumen persistente
montado en `/data`, sin el cual se borran proveedores, clientes y listas en
cada despliegue.

Mientras la web esté caída, además:

- Las direcciones cortas de descarga (`totalplayer.app/apk/tv`) no funcionan.
  Los APK siguen donde se publican, en la *release* `apk-pruebas` de GitHub.
- La aplicación nativa de Android **no puede entrar**: pide el catálogo y los
  enlaces a `totalplayer.app`. Lo mismo el `.exe` de Windows y las de Samsung
  y LG, que son envoltorios de `/tv`.

Comprobar si ha vuelto es un segundo:

```bash
curl -sS -o /dev/null -w "%{http_code}\n" https://totalplayer.app/api/version
```

---

## 2. Ramas, GitHub y CI

Repositorio: **`josekgullon-sudo/xtreamplayer`**.

| Rama | Para qué | Estado |
| --- | --- | --- |
| `claude/rediseno-punto-1-ehxhe4` | Donde se desarrolla | `695c2e5` |
| `claude/xtream-m3u-web-player-pnl9pn` | **La que despliega Railway** | `695c2e5`, idéntica |
| `main` | Abandonada | Unos 50 commits por detrás |

Las dos primeras se mantienen iguales: se comete en la de desarrollo y se
empuja a las dos seguidas. No hay *pull requests* abiertos y no se abre
ninguno salvo que el usuario lo pida.

Cuatro flujos de GitHub Actions, todos en verde en `695c2e5`:

| Flujo | Qué hace | Cuándo |
| --- | --- | --- |
| `pruebas.yml` | Las 44 suites de `qa/todo.sh` | Cada empujón (unos 8 min) |
| `apps-android.yml` | Compila las tres aplicaciones de Android | Cambios en `apps/` |
| `publicar-apk.yml` | Publica los tres APK en la *release* `apk-pruebas` | Cambios en `apps/` |
| `publicar-exe.yml` | El instalador de Windows, en `exe-pruebas` | Cambios en `apps/escritorio/` |

El de publicar APK va **de uno en uno** (`concurrency`): el mismo commit se
empuja a dos ramas con segundos de diferencia y las dos publicaciones se
peleaban por la misma etiqueta.

Lo último publicado: APK **versión 3.5** (`versionCode` 35), compilados de
`695c2e5` el 6 de septiembre. El de Fire TV y móvil es
`totalplayer-tele-nativo.apk`.

---

## 3. Qué se hizo en las últimas sesiones

El hilo era el plan de `docs/REDISEÑO.md`: nueve puntos para que lo que ve el
cliente esté a la altura de lo que ya hace el motor. Se hizo en cinco tandas,
más un repaso final de la tele con el aparato delante.

**El cliente dejaba de poder ver la tele dentro de la aplicación.** Dos
callejones sin salida, los dos arreglados:

- El APK del móvil envuelve `/player`, y `/player` le enseñaba al cliente de
  un proveedor un cartel que le mandaba a instalarse la aplicación… dentro de
  la aplicación. La decisión de quién ve la tele y quién ve el cartel vive
  ahora en un solo sitio, `lib/envoltorio.ts`, y la vigila `qa/envoltorio.js`.
- Y una vez dentro, el cliente se encontraba la pantalla de bienvenida
  pidiéndole que pegara una lista M3U: el reproductor no cargaba nunca la
  lista que el servidor ya sabía resolver. Se carga en `PlayerApp` desde
  `/api/customer/me`.

**Reproductor propio** (`components/player/VideoPlayer.tsx`). Fuera los mandos
del navegador, que son los de un ratón: título, saltos de diez y treinta
segundos, siguiente episodio, selector de audio y subtítulos, y manejo con
mando. El idioma elegido se recuerda, que una serie son diez capítulos.

**Seguir viendo, en la cuenta y no en el aparato** (tabla `vistos`,
`lib/vistos.ts`, `/api/vistos`). Se empieza en el móvil y la tele del salón lo
ofrece. Dos umbrales que importan: por debajo del 3% no se apunta —poner algo
diez segundos no es haberlo empezado— y pasado el 92% sale de la fila.

**Perfil ocupado y PIN** (`lib/provider.ts`, `app/api/profiles/`). Pasarse del
cupo de aparatos era un error seco y una llamada al proveedor; ahora el error
trae la lista de los aparatos del cliente y un botón para cerrar uno y entrar.
El PIN de cuatro cifras protege el perfil de los mayores, que es al revés de
lo que parece: el del niño tiene que poder abrirlo él.

**Ajustes** (`components/player/Ajustes.tsx` y `AjustesActivity` en la
nativa). Es el punto 7 del rediseño, hecho en los dos sitios: el idioma que se
eligió mal, los aparatos que ocupan el cupo y **quién falla cuando algo no se
ve**, que lo sabe el servidor y no el aparato (`app/api/diag/proveedor`).
Las tres llamadas al proveedor que más se ahorran.

**La nativa, a la par** (versión 3.4 y 3.5): catch-up —lo que ya se emitió—,
selector de audio y subtítulos, búsqueda por voz con el micrófono del mando, y
el repaso del inicio que pidió el usuario con la tele delante:

- La fila «En directo ahora» eran los catorce primeros canales de la lista
  tal cual venían, que en cualquier lista de IPTV son el mismo canal a cuatro
  tamaños: la pantalla de inicio era una pared de números azules.
  `Catalogo.sinRepetirCalidades` deja cada canal una vez, y debajo del nombre
  va lo que están echando.
- Fila nueva «Tus canales», con lo marcado y lo que más se pone.
- «TV en directo» se abre dentro de una carpeta y no en la lista de carpetas,
  por la última que se usó.
- Y un fallo de verdad: la guía no cabía debajo del vídeo y se cortaba, así
  que **«lo que ya se emitió» no se veía nunca en un televisor** aunque sus
  renglones sean los únicos que se pueden pulsar. Ahora el bloque se desplaza.

---

## 4. Lo que queda

En este orden, que es el de lo que más se nota:

1. **Levantar la web otra vez.** Sin esto no hay nada que probar: ni el
   reproductor, ni las aplicaciones, ni los paneles. Railway, `DEPLOY.md`,
   volumen en `/data`.

2. **Mirar la nativa con el aparato delante.** La última pasada del inicio y
   del directo se hizo **sin verla**: aquí no hay emulador, así que va
   razonada desde el código y de una foto que mandó el usuario, y verificada
   solo con `comprobar.py`, `layouts-cuadran.py` y la compilación. Quedó
   pedida una foto de «TV en directo» con un canal puesto para hacer esa
   pantalla mirándola.

3. **Punto 8 del rediseño: descargas en la web.** En la nativa ya están
   (`apps/comun`, `DescargasActivity`). Hay que decidir dónde se guarda el
   fichero en un navegador y qué pasa cuando caduca la suscripción.

4. **«Seguir viendo» en la nativa.** El servidor ya lo guarda y la web ya lo
   escribe; la nativa ni lo apunta ni lo lee. Son dos cosas: que
   `ReproductorActivity` mande el avance cada quince segundos, y una fila en
   el inicio. Con eso, empezar algo en el móvil y seguirlo en el Fire TV.

5. **Punto 9: los idiomas de la interfaz.** Proyecto aparte, no un retoque:
   los textos están escritos a pelo dentro de cada pantalla, en la web y en
   Android. Es lo que abre la puerta a vender a proveedores de fuera.

---

## 5. Decisiones que esperan al usuario

- **Acortar los vales de las imágenes del catálogo.** Cada carátula y cada
  logotipo llevan hoy un vale cifrado con la dirección dentro
  (`lib/vale.ts`, `app/api/img`), y en una lista grande eso es mucha cadena
  repetida en cada petición. Se propuso un vale atado al origen más la ruta en
  claro. No se tocó porque toca seguridad y el usuario no se pronunció.

- **Fusionar a `main`.** Lleva cincuenta commits por detrás y Railway
  despliega la rama de trabajo. Mientras siga así, `main` es una trampa: quien
  la mire creerá que el proyecto está donde estaba en verano.

---

## 6. Lo que no se pudo comprobar nunca

Dicho para que nadie lo dé por bueno:

- **Las pantallas de la nativa.** No hay SDK ni emulador de Android en este
  entorno. Lo que se puede afirmar de ellas es que compilan y que sus
  identificadores cuadran, no que se vean bien.
- **El directo de verdad en las pruebas.** El Chromium de Playwright no trae
  códecs propietarios, así que el MPEG-TS de Xtream no se reproduce. Las
  suites comprueban la forma de la pantalla, no la imagen.
- **Nada contra un proveedor real.** Todo el escenario de pruebas es un panel
  Xtream simulado (`qa/mock-iptv.js`).
