<p align="center">
  <img src="RoxLog/Assets.xcassets/AppIcon.appiconset/icon.png" width="120" alt="Icono de RoxLog">
</p>

<h1 align="center">RoxLog</h1>

<p align="center">De la pizarra a tu muñeca.<br>App de iPhone y Apple Watch para registrar entrenos funcionales.</p>

Haces una foto al entreno, RoxLog lo convierte en estaciones y lo registras en el reloj. Al terminar, en el iPhone ves el tiempo, el ritmo y el pulso de cada una.

## Qué hace

**En el iPhone**
- Crea entrenos desde una foto, desde texto o a mano, y permite corregirlos antes de guardarlos.
- Reconoce ejercicios escritos de muchas formas, en español e inglés: "wall balls", "wallball" y "wb" son lo mismo.
- Muestra de cada estación el tiempo y el pulso medio y máximo, y en las carreras también el ritmo por km.
- Guarda las transiciones aparte, para que no se sumen al tiempo de los ejercicios.

**En el Apple Watch**
- Marca cada estación con Hecho y Empezar, en pantalla o pulsando a la vez la corona y el botón lateral.
- Tiene cuatro pantallas: estación actual, total, parciales y lo que queda.
- Si hay descanso planificado, avisa al acabar y lo siguiente empieza solo.
- Registra el entreno en Salud como tipo "Otro".

## Formatos

| Formato | Cómo avanza |
| --- | --- |
| Rondas y for time | Hecho y Empezar en cada estación |
| Time cap | Termina con lo que llegue antes: las rondas o el tiempo |
| AMRAP | Hecho y Empezar hasta que se acaba el tiempo; cuenta las rondas |
| EMOM y variantes | Sin pulsar nada: cuenta atrás, ejercicio que toca y el siguiente |
| Tabata e intervalos | Trabajo y descanso automáticos |

Un mismo entreno puede mezclar bloques de formatos distintos.

## Requisitos

- Xcode 27
- iPhone con iOS 26 o posterior
- Apple Watch con watchOS 26 o posterior
- Para que la IA lea la foto directamente: iOS 27 y Apple Intelligence. Sin ellos, se extrae el texto de la foto y se interpreta.

## Instalación

1. Clona el repositorio y abre `RoxLog.xcodeproj`.
2. En *Signing & Capabilities*, elige tu equipo en los dos targets: **RoxLog** y **RoxLogWatch**.
3. Activa el modo de desarrollador en el iPhone y en el reloj (*Ajustes > Privacidad y seguridad*).
4. Elige el esquema **RoxLog** y tu iPhone, y pulsa **⌘R**.
5. Si la app no aparece en el reloj, usa el esquema **RoxLogWatch** con tu Apple Watch como destino.
6. La primera vez, confía en tu cuenta desde *Ajustes > General > VPN y gestión de dispositivos* y acepta los permisos de Salud en el reloj.

<details>
<summary>Si Xcode dice que el identificador está ocupado</summary>

Cámbialo en los dos targets. El del reloj debe ser el del iPhone más `.watchkitapp`. Pon también el del iPhone en *Build Settings > WKCompanionAppBundleIdentifier* del target RoxLogWatch.

</details>

## Estructura

| Carpeta | Contenido |
| --- | --- |
| `Shared` | Modelos, motor del entreno, lector de texto, diccionario de ejercicios, tema y sincronización |
| `RoxLog` | App de iPhone: entrenos, editor, lectura de fotos e historial |
| `RoxLogWatch` | App del reloj: sesión de entreno, pantallas y conexión con Salud |
| `Config` | Permisos y configuración de la app del reloj |

Para personalizarla:
- **Colores y tamaños:** `Shared/Theme.swift`
- **Nombres de ejercicios:** `Shared/ExerciseDictionary.swift`
- **Pantallas del reloj:** `MetricsPages`, en `RoxLogWatch/SessionView.swift`

## Tecnología

SwiftUI, HealthKit, WatchConnectivity, Vision, Foundation Models y Swift Charts. No usa servidor ni dependencias externas.

## Limitaciones conocidas

- Si la app del reloj se cierra a mitad de un entreno, ese entreno no se recupera.
- La IA que lee fotos no funciona en el simulador; allí se usan las reglas de texto.

## Créditos

Tipografía [Barlow Condensed](https://github.com/jpt/barlow), con licencia [SIL Open Font License](Shared/Fonts/BarlowCondensed-OFL.txt).
