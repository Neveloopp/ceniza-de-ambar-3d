# ASSETS — Ceniza de Ámbar 3D

Este documento cubre **solo** el proyecto `3d/`. La procedencia y las licencias de la release
2D están en [`../game/ASSETS.md`](../game/ASSETS.md).

## 1. Declaración de autoría y alcance

La demo 3D combina dos familias de recursos:

1. **Modelos 3D CC0 de Kenney**, usados sin modificar y escalados/rotados en tiempo de
   ejecución al montar el nivel.
2. **Recursos originales del proyecto Ceniza de Ámbar** (retratos, ilustraciones, fuentes OFL,
   música, efectos, voz y textos), reutilizados desde la release 2D 1.1.0. No se ha importado
   arte, música, mapas ni textos de otros videojuegos.

No se usan tecnologías web ni recursos descargados en tiempo de ejecución. Toda la voz viaja
pregrabada dentro de la APK.

## 2. Modelos 3D: packs CC0 de Kenney

Inventario verificado en `assets/models/` (solo `.glb`, sin `.import`):

| Pack | Versión | Modelos | Texturas | Licencia | Origen |
|---|---:|---:|---:|---|---|
| Mini Characters | 2.0 | 8 | 1 atlas | CC0 1.0 | <https://kenney.nl/assets/mini-characters> |
| Mini Dungeon | 2.0 | 30 | 1 atlas | CC0 1.0 | <https://kenney.nl/assets/mini-dungeon> |
| Nature Kit | 2.1 | 51 | — | CC0 1.0 | <https://kenney.nl/assets/nature-kit> |
| Fantasy Town Kit | 2.0 | 39 | 1 atlas | CC0 1.0 | <https://kenney.nl/assets/fantasy-town-kit> |
| **Total** | | **128** | **3** | | |

Los textos de licencia completos están en `assets/licenses/Kenney_*_CC0.txt`. CC0 permite uso
personal, educativo y comercial sin atribución; aun así se acredita a **Kenney**
(www.kenney.nl) por cortesía. Los packs no incluyen música ni sonidos.

### Uso en la demo

- **Mini Characters:** Iria, Maren, Tilo, enemigos comunes y jefe.
- **Mini Dungeon:** Cripta, muros, columnas, cofre, rocas, barriles y estandartes.
- **Nature Kit:** árboles, arbustos, flores, rocas, troncos, hoguera y estatuas del santuario.
- **Fantasy Town Kit:** casas, tejados, fuente, puestos, carro, faroles, vallas y letreros.

Los modelos se instancian mediante `LevelKit` y comparten los materiales originales de cada
pack. No se han retocado las mallas ni las texturas.

## 3. Recursos reutilizados de la release 2D 1.1.0

Todos son originales del proyecto, salvo las fuentes OFL indicadas en la sección 4. Se
copiaron byte a byte desde `game/assets/`; se verificó su coincidencia por MD5.

| Tipo | Archivos | Ubicación en `3d/` | Uso en la demo |
|---|---:|---|---|
| Retratos | 17 | `assets/portraits/` | Se usan 5: `iria`, `maren`, `tilo`, `liria` y `coro`. El resto queda para ampliaciones. |
| Ilustraciones | 3 | `assets/illustrations/` | Título, prólogo y epílogo. |
| Fondo de mapa | 1 | `assets/maps/cripta.png` | Arte de la presentación del jefe. |
| Efecto | 1 | `assets/effects/glow_amber.png` | Brillo del Pulso de Eco. |
| UI táctil | 7 | `assets/ui/` | Icono, joystick, botones redondos y variantes. |
| Fuentes | 5 | `assets/fonts/` | Cinzel, Alegreya, Alegreya Italic, Alegreya Sans y Alegreya Sans Bold. |
| Música | 5 | `assets/audio/music/` | `title`, `valle`, `dungeon`, `boss`, `ending` (WAV mono, 22 050 Hz). |
| Efectos de sonido | 26 | `assets/audio/sfx/` | Ataque, impacto, daño, muerte, esquiva, pulso, cofre, puerta, santuario, eco, faro, guardado, misión, UI, jefe, curación, moneda, fuego, recogida, proyectil, etc. |
| Voz en off | 10 | `assets/audio/voice/` | Prólogo (4), jefe (2) y epílogo (4); MP3 pregrabados. |

Tamaño aproximado: **17 MB** de `assets/` (128 modelos, 3 atlas, audio y arte 2D). La voz suma
**496 KB**.

### Música y efectos

Los cinco temas y los 26 efectos son sintetizados y forman parte de la banda sonora original
de Ceniza de Ámbar. No contienen samples de terceros. La música se reproduce en bucle mediante
el bus **Música**; los efectos usan el bus **Efectos** con un pool de ocho canales.

### Voz en off

Los 10 clips son parte de los 47 clips originales de la release 2D. Se generaron con
`edge-tts`, voz neural `es-ES-ElviraNeural`, a partir de los textos del juego. Se distribuyen
pregrabados: **el juego no llama a ningún servicio de TTS en tiempo de ejecución**. Si se
redistribuye el audio con fines comerciales deben revisarse las condiciones del servicio de
voz utilizado.

### Retratos e ilustraciones

Los retratos y las tres ilustraciones se dibujaron para el proyecto 2D con las herramientas
de `game/tools/`. No se han modificado para la demo 3D; el lector narrativo los escala y los
presenta con viñeta.

## 4. Fuentes tipográficas

| Archivo | Familia | Origen | Licencia | Texto |
|---|---|---|---|---|
| `Cinzel.ttf` | Cinzel | Google Fonts (`ofl/cinzel`) | SIL OFL 1.1 | `OFL-Cinzel.txt` |
| `Alegreya.ttf` | Alegreya | Google Fonts (`ofl/alegreya`) | SIL OFL 1.1 | `OFL-Alegreya.txt` |
| `Alegreya-Italic.ttf` | Alegreya Italic | Google Fonts (`ofl/alegreya`) | SIL OFL 1.1 | `OFL-Alegreya.txt` |
| `AlegreyaSans-Regular.ttf` | Alegreya Sans | Google Fonts (`ofl/alegreyasans`) | SIL OFL 1.1 | `OFL-AlegreyaSans.txt` |
| `AlegreyaSans-Bold.ttf` | Alegreya Sans Bold | Google Fonts (`ofl/alegreyasans`) | SIL OFL 1.1 | `OFL-AlegreyaSans.txt` |

Orígenes:

- <https://github.com/google/fonts/tree/main/ofl/cinzel>
- <https://github.com/google/fonts/tree/main/ofl/alegreya>
- <https://github.com/google/fonts/tree/main/ofl/alegreyasans>

La OFL permite usar, estudiar, modificar y redistribuir las fuentes siempre que se conserve la
licencia y no se venda la fuente por separado. Los textos completos viajan en `assets/fonts/`.

## 5. Datos narrativos

- `data/cutscenes.json`: tres escenas, 10 páginas, 10 voces, imágenes y música.
- `data/dialogues.json`: seis diálogos (Maren ×4, Tilo y Eco de Liria) con retratos y
  elecciones.
- `data/default_bus_layout.tres`: buses Maestro, Música, Efectos y Voz.

Los textos son originales y se escribieron para este proyecto.

## 6. Motor y herramientas de compilación

| Componente | Uso | Licencia |
|---|---|---|
| Godot Engine 4.7.2 | motor y runtime | MIT |
| Plantillas Android de Godot 4.7.2 | base del APK | MIT |
| JDK 21 (Temurin) | compilación y firma | GPLv2 con Classpath Exception |
| Android SDK / build-tools 35 y 36 | compilación, alineación y verificación | Apache 2.0 |
| Python 3.12 | validador estático | PSF |
| Xvfb + Mesa lavapipe | capturas de verificación, solo desarrollo | MIT / Apache 2.0 |

Godot se distribuye bajo licencia MIT: <https://godotengine.org/license>. El APK incluye el
runtime, no el editor. Las herramientas de `tools/`, `tests/` y los keystores se excluyen del
paquete.

## 7. Recursos no utilizados y ausencias deliberadas

- Se copiaron **17 retratos** del proyecto 2D, pero la demo usa **5**. Los otros 12 no se
  referencian en `data/`; como el preset exporta todos los recursos (`all_resources`), también
  viajan en la APK y se conservan para futuras ampliaciones.
- No hay modelos, texturas, música ni SFX de terceros fuera de los packs CC0 y las fuentes
  OFL documentadas.
- No hay anuncios, compras, cuentas, analítica, contenido descargable ni llamadas de red.
- La demo no incluye las 11 regiones, los 6 jefes ni los 4 finales de la campaña 2D. Solo
  Robledal, el santuario, la Cripta y La Raíz.

## 8. Verificación de licencias y referencias

`tools/validate_3d.py` comprueba:

- que las cuatro licencias CC0 existan, declaren CC0 y acrediten a Kenney;
- que existan los tres textos OFL de las fuentes;
- que todos los `res://` citados en scripts, escenas y datos existan;
- que cada `play_sfx`/`play_music` tenga su archivo;
- que los modelos citados por `LevelKit` existan y no estén vacíos;
- que los retratos, ilustraciones, voces y música de las escenas existan;
- que no haya `HTTPRequest`, `JavaScriptBridge`, `WebView`, `http://` ni `https://` en el
  código de juego;
- que la versión, paquete, arquitectura y permisos de exportación sean los esperados.

Resultado de la última ejecución: **367 comprobaciones, 0 errores**.
