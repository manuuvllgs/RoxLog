<p align="center">
  <img src="RoxLog/Assets.xcassets/AppIcon.appiconset/icon.png" width="120" alt="Icono de RoxLog">
</p>

<h1 align="center">RoxLog</h1>

<p align="center">De la pizarra a tu muñeca.<br>App de iPhone y Apple Watch para registrar entrenos funcionales.</p>

Haces una foto al entreno, RoxLog lo convierte en estaciones y lo registras en el reloj. Al terminar, en el iPhone ves el tiempo, el ritmo y el pulso de cada una.

## Qué hace

**Crear entrenos**
- Desde una foto, desde texto o a mano, y siempre se pueden corregir antes de guardarlos.
- Reconoce unos 200 ejercicios escritos de muchas formas, en español e inglés: "wall balls", "wallball" y "wb" son lo mismo.
- Entiende las abreviaturas de material: "10 db clean" son 10 cleans con mancuernas.
- Los tiempos se ponen con ruedas, como en el Temporizador del iPhone, o con el teclado.

**Pesos por defecto**
- Pone el peso oficial de Hyrox en las pruebas que lo llevan, según sexo y categoría (Open o Pro).
- Permite crear un perfil personalizado, con pesos propios para esas pruebas y para cualquier otro ejercicio con peso.
- Si el entreno ya lleva un peso escrito, manda ese. Se puede cambiar en cada estación, antes o después de entrenar.

**Ver los resultados**
- De cada estación: tiempo, pulso medio y máximo, y ritmo o calorías por minuto.
- En las carreras, la distancia objetivo y, aparte, la que midió el reloj.
- Las transiciones se guardan por separado, para que no se sumen al tiempo de los ejercicios.
- Una gráfica de pulso con la línea coloreada por zonas y el fondo por ejercicio. Tiene zoom, y al tocar un tramo dice qué ejercicio es.
- La primera vez trae un entreno de ejemplo, que se puede borrar.

**En el Apple Watch**
- Marca cada estación con Hecho y Empezar, en pantalla o pulsando a la vez la corona y el botón lateral.
- Tiene cuatro pantallas: estación actual, total, parciales y lo que queda.
- En las carreras muestra los metros que llevas y el ritmo. Es solo información: la carrera la terminas tú.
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

## Ritmos y zonas

| Estación | Por distancia | Por calorías |
| --- | --- | --- |
| Carrera | min/km | |
| Remo y SkiErg | min/500 m | cal/min |
| BikeErg, assault y echo | min/1000 m | cal/min |

El ritmo sale de la distancia objetivo y el tiempo real. En EMOM y Tabata no se calcula con el objetivo, porque el tiempo lo marca el reloj.

Las zonas de pulso son porcentajes de la frecuencia máxima, que se pone en Ajustes (190 si está vacía): Z1 por debajo del 60 %, Z2 del 60 al 70 %, Z3 del 70 al 80 %, Z4 del 80 al 90 % y Z5 a partir del 90 %.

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
| `Shared` | Modelos, motor del entreno, lector de texto, diccionario de ejercicios, pesos, zonas de pulso, tema y sincronización |
| `RoxLog` | App de iPhone: entrenos, editor, lectura de fotos, historial con gráfica y ajustes |
| `RoxLogWatch` | App del reloj: sesión de entreno, pantallas y conexión con Salud |
| `Config` | Permisos y configuración de la app del reloj |
| `public/img` | Fotos originales de los fondos; la app usa copias recortadas |

Para personalizarla:
- **Colores y tamaños:** `Shared/Theme.swift`
- **Ejercicios, sus nombres y abreviaturas:** `Shared/ExerciseDictionary.swift`
- **Pesos oficiales:** `Shared/Division.swift`
- **Fondos:** `RoxLog/Backdrops.swift` y las imágenes `Fondo…` de `RoxLog/Assets.xcassets`
- **Entreno de ejemplo:** `Shared/ExampleSession.swift`
- **Pantallas del reloj:** `MetricsPages`, en `RoxLogWatch/SessionView.swift`

## Tecnología

SwiftUI, HealthKit, WatchConnectivity, Vision, Foundation Models y Swift Charts. No usa servidor ni dependencias externas.

## Limitaciones conocidas

- Si la app del reloj se cierra a mitad de un entreno, ese entreno no se recupera.
- La distancia en directo es una estimación del reloj, sin GPS: en series cortas puede desviarse.
- El reloj no mide metros ni calorías de las máquinas: esos ritmos usan el objetivo del entreno.
- La IA que lee fotos no funciona en el simulador; allí se usan las reglas de texto.

## Créditos

Fotos del centro Full Hybrid (Jaén), usadas con su permiso.

Tipografía [Barlow Condensed](https://github.com/jpt/barlow), con licencia [SIL Open Font License](Shared/Fonts/BarlowCondensed-OFL.txt).
