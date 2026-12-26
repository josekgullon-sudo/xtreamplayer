# TOTALplayer para iPhone, iPad y Apple TV

Aplicación nativa en SwiftUI. iOS 17, iPadOS 17 y tvOS 17. No lleva ninguna
lista, canal ni credencial dentro: el usuario conecta la suya.

| Target | Aparato | Identificador |
| --- | --- | --- |
| `TotalPlayer` | iPhone y iPad | `app.totalplayer.ios` |
| `TotalPlayerTV` | Apple TV | `app.totalplayer.tvos` |

El código compartido está en `Sources/Shared`. Lo poco que cambia entre el
teléfono y la tele —el `@main`, Picture-in-Picture y AirPlay— vive en
`Sources/iOS` y `Sources/tvOS`.

## Generar el proyecto en un Mac

Hace falta Xcode 15 o posterior y [XcodeGen](https://github.com/yonaskolb/XcodeGen):

```bash
brew install xcodegen
cd apps/apple
xcodegen generate
open TotalPlayer.xcodeproj
```

`TotalPlayer.xcodeproj` no se guarda en el repositorio: se genera. Si cambias
`project.yml`, vuelve a ejecutar `xcodegen generate`.

## Team ID y firma

1. En Xcode, elige el target `TotalPlayer` o `TotalPlayerTV`.
2. **Signing & Capabilities → Team**: tu equipo de Apple Developer.
3. El Team ID está en [developer.apple.com/account](https://developer.apple.com/account) → Membership.

Para compilar sin firmar, como hace GitHub:

```bash
xcodebuild build -project TotalPlayer.xcodeproj -scheme TotalPlayer \
  -destination "generic/platform=iOS Simulator" CODE_SIGNING_ALLOWED=NO
xcodebuild build -project TotalPlayer.xcodeproj -scheme TotalPlayerTV \
  -destination "generic/platform=tvOS Simulator" CODE_SIGNING_ALLOWED=NO
```

Las pruebas del parser M3U, del catálogo Xtream y de las rutas:

```bash
xcodebuild test -project TotalPlayer.xcodeproj -scheme TotalPlayer \
  -destination "platform=iOS Simulator,name=iPhone 16" CODE_SIGNING_ALLOWED=NO
```

## Probar en un aparato

- iPhone o iPad: cable, el aparato en modo desarrollador, Run en Xcode.
- Apple TV: Ajustes → Mandos y dispositivos → App de mando y dispositivos,
  o el emparejamiento de Xcode por red. En la tele, la entrada principal es
  el código de seis letras: se escribe desde el móvil, no con el mando.

La aplicación habla con `https://totalplayer.app`:

- `POST /api/customer/login` y `GET /api/customer/me`
- `POST /api/tv/code` y `GET /api/tv/code?code=`
- `GET /api/xtream` y `GET /api/m3u` con la galleta `xp_customer`
- `POST /api/tele/ver` para el enlace de vídeo
- `GET` y `POST /api/vistos` para «Seguir viendo»

Una lista propia (M3U o Xtream escrita en el aparato) se guarda en el
Llavero, no en `UserDefaults`. La sesión de un cliente de proveedor también:
la galleta, nunca la línea del proveedor.

## Archivar para TestFlight

Sin Xcode en el Mac: empuja una etiqueta `testflight-ios-1` (o `tvos` / `all`).
Los secretos y el paso a paso están en `TESTFLIGHT_CI.md`.

A mano, en un Mac con Xcode:

1. Sube `CURRENT_PROJECT_VERSION` en `project.yml` y regenera.
2. En Xcode: destino **Any iOS Device** o **Any tvOS Device**.
3. **Product → Archive**.
4. En el Organizer, **Distribute App → App Store Connect → Upload**.
5. En App Store Connect, espera a que el build termine de procesarse y
   asígnalo a TestFlight.

La revisión de Apple está en `APP_STORE_REVIEW.md`. Sin esas notas, un
reproductor IPTV se rechaza aunque compile.
