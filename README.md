# Ceniza de Ámbar 3D

Demo vertical jugable en **3D real** basada en el universo de **Ceniza de Ámbar**.
Es un proyecto independiente de la release 2D 1.1.0: no la modifica ni la sustituye.

- **Estudio:** Estudio Sombra y Luz (ficticio)
- **Versión del prototipo:** 0.1.0 (versionCode 1)
- **Paquete Android:** `com.sombraluz.cenizaambar3d`
- **Motor:** Godot 4.7.2 + GDScript
- **Plataforma objetivo:** Android, horizontal, arm64-v8a
- **Render:** GL Compatibility (`gl_compatibility`)
- **Idioma:** español
- **Estado:** pre-release de prototipo en GitHub; **no probado en Android real**
- **Repositorio:** <https://github.com/Neveloopp/ceniza-de-ambar-3d>
- **Release:** <https://github.com/Neveloopp/ceniza-de-ambar-3d/releases/tag/v0.1.0>

> **Límite de verificación:** el código, los datos, la suite headless, el validador estático,
> la exportación y la firma de las APK se comprueban en este entorno. **No hay dispositivo
> Android ni emulador con KVM**, así que no se ha instalado la APK, no se ha probado el tacto
> real, no se ha escuchado el audio en hardware, no se ha renderizado con GL Compatibility y no
> se ha medido el rendimiento. La release se publica como **pre-release de prototipo** con estas
> limitaciones explícitas. Léase [`TEST_REPORT.md`](TEST_REPORT.md) antes de afirmar que el
> juego funciona en móvil.

## 1. Qué incluye la demo

Una sola partida continua en un mapa 3D:

1. **Título y prólogo narrado.** Cuatro páginas con ilustración, retrato, voz y música.
2. **Robledal.** Aldea con Maren, Tilo, hoguera, puestos, casas y senderos.
3. **Bosque y ecos.** Enemigos comunes, vegetación con colisión, cofre y eco opcional.
4. **Santuario de la Brasa**, al oeste. Al despertarlo se desbloquea el **Pulso de Eco**, se
   abre la puerta de la Cripta y se activa un punto de control.
5. **Cripta de las Raíces**, al norte. Entrada, punto de control y presentación del jefe.
6. **La Raíz que Sueña**, jefe de tres fases con golpe sísmico, espinas dirigidas y llamada de
   ecos.
7. **Epílogo narrado y pantalla de victoria** con ecos derrotados, caídas y tiempo de partida.

También hay muerte con reaparición en el último punto de control, guardado con checksum y
respaldo `.bak`, ajustes persistentes, pausa y controles táctiles.

## 2. Controles

### Teclado y ratón

| Acción | Entrada |
|---|---|
| Mover | `WASD` o flechas |
| Cámara | Ratón (clic para capturar el puntero) |
| Golpe | `J` o clic izquierdo; tres golpes encadenados |
| Esquivar | `Espacio`, con invulnerabilidad breve |
| Interactuar | `E` |
| Pulso de Eco | `Q` (se desbloquea en el santuario) |
| Pausa | `Esc` |

### Táctil (Android)

- **Joystick** en la mitad izquierda para moverse.
- **Arrastrar** en la mitad derecha para girar la cámara.
- Botones **GOLPE**, **ESQUIVA**, **USAR** y **PULSO**.
- Botón de pausa en la esquina superior derecha.
- Los controles táctiles se activan automáticamente en Android y pueden desactivarse en los
  ajustes.

## 3. Sistemas implementados

- **Combate:** combo de tres golpes (10 / 12 / 20 de daño), esquiva con i-frames, Pulso de Eco
  en área (34 de daño, 6 s de recarga), retroceso, sacudida de cámara y cifras de daño.
- **Enemigos:** seis ecos comunes con vida, persecución, telegrafía y ataque; los ecos
  invocados por el jefe usan el mismo sistema.
- **Jefe:** 420 de vida y tres fases al 66 % y 33 %; invoca ayudantes, acelera el movimiento y
  alterna golpe sísmico, espinas y ataques cuerpo a cuerpo.
- **Progreso:** misión principal en cinco pasos (`hablar_maren` → `santuario` → `cripta` →
  `jefe` → `victoria`), banderas de santuario, puerta, Cripta y jefe, y puntos de control en
  aldea, santuario y Cripta.
- **Guardado:** un archivo JSON con versión, marca de tiempo, checksum SHA-256 y copia `.bak`;
  si el archivo principal está corrupto se recupera el respaldo.
- **Ajustes:** volúmenes de maestro, música, efectos y voz; sensibilidad de cámara; sacudida;
  vibración; pantalla completa y controles táctiles. Se guardan en `user://`.
- **Narración:** tres escenas (prólogo, jefe y epílogo) con 10 páginas y 10 clips de voz
  pregrabados; retratos, ilustración, avance manual/automático y botón de salto.
- **Accesibilidad básica:** subtítulos siempre visibles en diálogos y escenas, volumen de voz
  independiente y opción de desactivar sacudida.

## 4. Requisitos y ejecución

Probado con Godot **4.7.2.stable.official.ed1daf0bf**.

```bash
# Abrir el proyecto en el editor
/home/container/tools/godot/godot --path /home/container/sigmax-revival/3d --editor

# Ejecutar en escritorio
/home/container/tools/godot/godot --path /home/container/sigmax-revival/3d
```

El proyecto usa **GL Compatibility** para Android. En este contenedor no hay GLX ni EGL
funcionales, por lo que las capturas de verificación se generaron con Vulkan Mobile sobre
lavapipe; eso **no valida** el renderizador que usará el APK.

## 5. Pruebas y herramientas

```bash
cd /home/container/sigmax-revival/3d

# Suite headless de flujo completo
timeout 300 /home/container/tools/godot/godot --headless --fixed-fps 60 \
  --path . res://tests/TestRunner.tscn

# Validador estático de recursos, datos, licencias y exportación
/home/container/tools/py/bin/python tools/validate_3d.py

# Capturas (requiere Xvfb + lavapipe; no es el render de Android)
xvfb-run -a -s "-screen 0 1280x720x24" \
  /home/container/tools/godot/godot --path . --display-driver x11 \
  --rendering-driver vulkan --rendering-method mobile --fixed-fps 60 \
  res://tests/CaptureShots.tscn
```

Resultados de la última ejecución: **174 comprobaciones headless, 0 fallos** y
**367 comprobaciones estáticas, 0 errores**. El detalle, los comandos de exportación y las
limitaciones están en [`TEST_REPORT.md`](TEST_REPORT.md).

Las capturas de referencia están en `tests/shots/` (12 imágenes: título, prólogo, aldea, Maren,
diálogo, aproximación y despertar del santuario, puerta, Cripta, jefe, epílogo y victoria).

## 6. Exportación Android

```bash
cd /home/container/sigmax-revival/3d
TMPDIR=/home/container/tmp \
_JAVA_OPTIONS='-Djava.io.tmpdir=/home/container/tmp' \
timeout 700 /home/container/tools/godot/godot --headless --path . \
  --export-release "Android" build/ceniza-de-ambar-3d-0.1.0.apk

TMPDIR=/home/container/tmp \
_JAVA_OPTIONS='-Djava.io.tmpdir=/home/container/tmp' \
timeout 700 /home/container/tools/godot/godot --headless --path . \
  --export-debug "Android Debug" build/ceniza-de-ambar-3d-0.1.0-debug.apk
```

Las APK de esta verificación miden **32 583 046 bytes** (release) y **34 398 053 bytes**
(debug). Los SHA-256, la firma v2/v3, la alineación y el contenido verificado están en
[`TEST_REPORT.md`](TEST_REPORT.md). La release pública está en
<https://github.com/Neveloopp/ceniza-de-ambar-3d/releases/tag/v0.1.0>.

Los keystores de desarrollo están en `build/` y están excluidos del control de versiones. No se
distribuyen con el código.

## 7. Estructura

```
3d/
├── assets/              modelos Kenney, texturas, fuentes, retratos, arte y audio
├── data/                cutscenes.json, dialogues.json y bus de audio
├── scenes/Main.tscn     escena principal
├── scripts/
│   ├── actors/          Iria, enemigos y jefe
│   ├── autoload/        EventBus, Settings, GameState, SaveSystem, AudioManager
│   ├── core/            fábrica de UI, efectos y cámara
│   ├── ui/              título, HUD, táctil, diálogos, pausa, historia y victoria
│   └── world/           construcción del mapa, interacciones y cámaras
├── tests/               suite headless, capturas y salidas visuales
├── tools/validate_3d.py validador estático
├── ASSETS.md            procedencia y licencias
├── TEST_REPORT.md       pruebas, empaquetado y límites
└── README.md
```

## 8. Licencias y créditos

- **Modelos 3D:** packs CC0 de **Kenney** — Mini Characters, Mini Dungeon, Nature Kit y
  Fantasy Town Kit. No se requiere atribución, pero se acredita en [`ASSETS.md`](ASSETS.md).
- **Arte, música, SFX y textos:** originales del proyecto Ceniza de Ámbar, reutilizados desde
  la release 2D 1.1.0.
- **Fuentes:** Cinzel, Alegreya y Alegreya Sans, bajo SIL Open Font License 1.1; los textos
  completos están en `assets/fonts/` y se incluyen en la APK junto con las licencias CC0 de
  `assets/licenses/`.
- **Voz:** sintética, generada con `edge-tts` (`es-ES-ElviraNeural`) a partir de los textos
  originales. Los MP3 viajan pregrabados; el juego no llama a ningún servicio de voz.
- **Motor:** Godot Engine 4.7.2, licencia MIT.

El juego no usa tecnologías web, anuncios, compras, cuentas ni servicios en línea.

## 9. Relación con la versión 2D

- La release 2D **1.1.0** sigue intacta en `/home/container/sigmax-revival/game`, con su tag
  `v1.1.0` y sus APK publicadas.
- La versión 3D vive en `/home/container/sigmax-revival/3d`, con paquete, versión y guardado
  propios.
- Comparten narrativa, retratos, ilustraciones, fuentes, música, SFX y clips de voz; no
  comparten código de juego, mapas ni estado de partida.

## 10. Estado y siguientes pasos

La demo está **completa en código y verificada en headless**, publicada como **pre-release de
prototipo** en [GitHub](https://github.com/Neveloopp/ceniza-de-ambar-3d/releases/tag/v0.1.0).
Antes de considerarla lista para distribución estable falta:

1. Instalar y jugar las APK en dispositivos Android reales (gama baja y media).
2. Verificar tacto, safe areas, audio, vibración y ciclo de vida de la app.
3. Renderizar con GL Compatibility en hardware y medir velocidad, memoria y batería.
4. Hacer una partida manual completa y ajustar dificultad, cámara y legibilidad.
5. Revisar las condiciones de redistribución comercial de la voz sintética.
