# TEST_REPORT — Ceniza de Ámbar 3D

**Fecha de verificación:** 2026-12-07
**Versión verificada:** 0.1.0 (versionCode 1)
**Proyecto:** `3d/` (Godot 4.7.2 + GDScript, GL Compatibility, Android arm64-v8a)
**Entorno:** Ubuntu 26.04.1 LTS, x86_64, 4 núcleos, 15 GiB de RAM, Godot
`4.7.2.stable.official.ed1daf0bf`, Python 3.12.16, JDK 21.0.13.1, Android build-tools 35 y 36.
**Veredicto corto:** la suite headless, el validador estático, la importación, las capturas de
verificación, la exportación, la firma y el contenido de las dos APK pasan. La demo se publica
como **pre-release de prototipo** en
<https://github.com/Neveloopp/ceniza-de-ambar-3d/releases/tag/v0.1.0>. **No se ha probado la APK
en un dispositivo Android ni se ha renderizado con GL Compatibility.**

## 1. Resumen de resultados

| Comprobación | Resultado | Fallos | Estado |
|---|---:|---:|---|
| Suite headless de flujo completo | 174 | 0 | **PASS** |
| Validador estático `tools/validate_3d.py` | 367 | 0 | **PASS** |
| Importación del editor en headless | 131 archivos de modelos (128 GLB + 3 atlas) | 0 | **PASS** |
| Capturas de verificación visual | 12 | — | **GENERADAS** |
| Export release | — | 0 | **PASS** |
| Export debug | — | 0 | **PASS** |
| Firma y alineación de APK | v2/v3, zipalign 4 | 0 | **PASS** |
| Contenido de APK | 10 voces, datos y assets | 0 | **PASS** |
| Instalación y ejecución en Android | — | — | **NO VERIFICADO** |
| Render GL Compatibility / rendimiento | — | — | **NO VERIFICADO** |
| Audio en hardware | — | — | **NO VERIFICADO** |

## 2. Comandos ejecutados

Desde `/home/container/sigmax-revival/3d`:

```bash
# Importación de recursos
/home/container/tools/godot/godot --headless --editor --quit

# Suite headless de flujo completo
timeout 300 /home/container/tools/godot/godot --headless --fixed-fps 60 \
  --path . res://tests/TestRunner.tscn

# Validador estático
/home/container/tools/py/bin/python tools/validate_3d.py

# Capturas (Xvfb + Vulkan Mobile + lavapipe, no es el render de Android)
export PATH=/home/container/tools/xvfb/usr/bin:$PATH
export LD_LIBRARY_PATH=/home/container/tools/vkroot/usr/lib/x86_64-linux-gnu:/home/container/tools/xvfb/usr/lib/x86_64-linux-gnu:/home/container/tools/xvfb/usr/lib:/home/container/tools/xvfb/lib/x86_64-linux-gnu:$LD_LIBRARY_PATH
export VK_ICD_FILENAMES=/home/container/tools/vkroot/usr/share/vulkan/icd.d/lvp_icd.json
export XDG_RUNTIME_DIR=/tmp/opencode/xdg
xvfb-run -a -s "-screen 0 1280x720x24" \
  /home/container/tools/godot/godot --path . --display-driver x11 \
  --rendering-driver vulkan --rendering-method mobile --audio-driver Dummy \
  --fixed-fps 60 res://tests/CaptureShots.tscn

# Exportación (TMPDIR fuera de la tmpfs de 100 MB)
TMPDIR=/home/container/tmp _JAVA_OPTIONS='-Djava.io.tmpdir=/home/container/tmp' \
  timeout 700 /home/container/tools/godot/godot --headless --path . \
  --export-release "Android" build/ceniza-de-ambar-3d-0.1.0.apk
TMPDIR=/home/container/tmp _JAVA_OPTIONS='-Djava.io.tmpdir=/home/container/tmp' \
  timeout 700 /home/container/tools/godot/godot --headless --path . \
  --export-debug "Android Debug" build/ceniza-de-ambar-3d-0.1.0-debug.apk
```

Los logs completos de la sesión quedaron en `/tmp/opencode/test3d_final2.log`,
`/tmp/opencode/capture6.log`, `/tmp/opencode/export3d_release.log` y
`/tmp/opencode/export3d_debug.log`. Las cifras relevantes se transcriben aquí.

## 3. Suite headless — 174/174

La suite arranca `Main.tscn`, recorre el flujo real de la demo y ejerce los sistemas y datos.
Grupos y comprobaciones:

| Grupo | Comprobaciones | Cobertura |
|---|---:|---|
| Arranque | 5 | carga de la escena, título, capa de juego, HUD y controles |
| Prólogo y mundo | 13 | nueva partida, páginas, salto, mundo, Iria, cámara, enemigos, jefe inactivo, guardado y spawn |
| Maren y primera misión | 9 | interacción, diálogo, pausa, elección, avance de misión, HUD y guardado |
| Santuario, puerta, cofre y ecos | 14 | brasa, apertura de puerta, pulso, haz, eco, cofre, curación y doble uso |
| Combate y pulso | 8 | daño cuerpo a cuerpo, pulso en área, recarga, muerte y contador de ecos |
| Pausa y ajustes | 11 | abrir/cerrar pausa, controles táctiles, límites de sensibilidad y persistencia |
| Muerte y punto de control | 6 | caída, contador, reaparición, vida completa, posición y desbloqueo del mundo |
| Cripta, jefe y final | 15 | entrada, checkpoint, intro, activación, barra, muerte del jefe, epílogo, victoria y estadísticas |
| Guardado y continuar | 8 | checksum, victoria, carga, título, Continuar, corrupción y respaldo `.bak` |
| Datos y assets | 80 | JSON, páginas, voces, retratos, música, SFX, modelos, ilustraciones y fuentes |
| Nueva partida | 4 | reinicio de misión, santuario, estadísticas y semilla |

Resultado: **174 comprobaciones, 0 fallos**.

Notas sobre el log:

- `ERROR: Parse JSON failed` y `WARNING: [SaveSystem] Se recuperó el respaldo del guardado`
  son **esperados**: la suite corrompe el guardado a propósito para comprobar la recuperación
  desde `.bak`.
- Al cerrar, Godot informó de **18 instancias ObjectDB y 7 recursos retenidos**. La suite llama
  a `LevelKit.clear_cache()`, `UIFactory.clear_cache()` y `AudioManager.clear_cache()` antes de
  salir; el aviso restante es de limpieza del motor y no afecta al flujo de juego.

## 4. Validador estático — 367/367

`tools/validate_3d.py` no abre el editor ni ejecuta el juego. Comprueba:

- **Referencias:** cada `res://` citado en scripts, escenas, pruebas, `project.godot` y
  `export_presets.cfg` existe.
- **Audio:** cada `play_sfx` y `play_music` tiene su WAV; hay 5 temas, 26 efectos y 10 voces.
- **Modelos:** cada modelo citado por `LevelKit` existe; 128 GLB y 3 atlas no están vacíos.
- **Narrativa:** `cutscenes.json` tiene prólogo, jefe y epílogo, 10 páginas, 10 voces, arte,
  retratos y música; `dialogues.json` tiene los 6 diálogos esperados, líneas y elecciones.
- **Proyecto:** versión 0.1.0, escena principal, GL Compatibility, orientación horizontal,
  autoloads, icono y paquete release/debug.
- **Exportación:** versionCode 1, arm64-v8a, permisos de vibración y wake lock, filtro de
  exclusión, inclusión de los textos de licencia y keystores.
- **Licencias:** cuatro textos CC0 de Kenney con acreditación y tres textos OFL de fuentes.
- **Sin web:** no hay `HTTPRequest`, `JavaScriptBridge`, `WebView`, `http://` ni `https://` en
  el código de juego.

Resultado: **367 comprobaciones, 0 errores**.

## 5. Verificación visual — 12 capturas

Generadas en `tests/shots/`:

1. `01_title` — título con ilustración original.
2. `02_prologue` — lector narrativo con arte, retrato y subtítulos.
3. `03_village` — Robledal, fuente, casas, Maren y Tilo.
4. `04_maren` — aproximación a Maren y etiqueta de interacción.
5. `05_dialogue` — diálogo con retrato y elecciones.
6. `06_shrine_approach` — camino al santuario desde el sendero.
7. `07_shrine_lit` — brasa despierta, haz y pulso desbloqueado.
8. `08_gate` — puerta de la Cripta abierta.
9. `09_crypt` — pasillo de la Cripta.
10. `10_boss` — Iria, La Raíz, barra de jefe, fase y telegrafía.
11. `11_ending` — epílogo narrado.
12. `12_victory` — pantalla de victoria con estadísticas.

Revisión visual básica:

- La escala de Iria, los edificios, el santuario y el jefe es coherente; la orientación de Iria
  de espaldas es correcta.
- El HUD es legible a 1280×720: vida, objetivo, pulso, barra de jefe, aviso y controles.
- El prólogo, el diálogo y el epílogo muestran arte, retrato y subtítulos sin recortes graves.
- Se corrigieron cinco detalles detectados en la primera pasada:
  - la cámara elástica ahora tiene en cuenta la capa de vegetación además del mundo;
  - se retiraron las etiquetas 3D duplicadas de santuario y Cripta que se solapaban con los
    títulos de zona del HUD;
  - el título de zona del HUD se movió al tercio inferior para no pisar los nombres de los NPC;
  - la captura del santuario se toma desde el sendero, no desde dentro de la vegetación;
  - la captura del jefe espera a que la cámara elástica se asiente para mostrar a Iria, al jefe
    y el título de zona a plena opacidad.

Límites de esta verificación:

- Las capturas se renderizaron con **Vulkan Mobile sobre lavapipe** bajo Xvfb porque este
  contenedor no tiene GLX ni EGL funcionales. **No validan el renderizador GL Compatibility**
  que usará el APK.
- Xvfb informa de pantalla táctil disponible; por eso las capturas muestran los controles
  táctiles. En Android es el comportamiento esperado, pero no se probó el tacto real.
- No se ha medido FPS, memoria, batería ni temperatura. No se ha jugado la demo completa a mano
  en hardware.

## 6. Exportación y verificación de APK

Las dos APK se exportaron el **2026-12-07** desde `3d/` con los presets `Android` y
`Android Debug`, usando los keystores de `build/` (excluidos del APK).

| APK | Bytes | MiB | SHA-256 |
|---|---:|---:|---|
| `build/ceniza-de-ambar-3d-0.1.0.apk` (release) | 32 583 046 | 31.07 | `9d775c0bc2ab1c5a03a48c2f6e3c7b6969b35ee6839a63a30bec2f12c3f1b31c` |
| `build/ceniza-de-ambar-3d-0.1.0-debug.apk` (debug) | 34 398 053 | 32.80 | `8f1951bdc92bfde33c88c1590fb2b815dbe80fc8899869a849af04e75f57561f` |

**Firma y alineación**

- `apksigner verify --verbose --print-certs`: ambas APK verifican con **v2 y v3**
  (v1, v3.1 y v4 no se usan).
- Release: certificado `CN=Estudio Sombra y Luz, O=Estudio Sombra y Luz, L=Vael, C=ES`;
  huella SHA-256 del certificado
  `1062f32c3f268fe39cee48a922db4b30f1ef448dc84785a07f31d4c7ad575eae`.
- Debug: certificado `CN=Android Debug, O=Android, C=US`; huella SHA-256
  `85a0d19cc789284f7b0e5d1e7b41b46dd414a18442dfac1fbdb23b30209c3bf7`.
- `zipalign -c -v 4`: **Verification successful** en ambas.

**Manifiesto**

| Campo | Release | Debug |
|---|---|---|
| Paquete | `com.sombraluz.cenizaambar3d` | `com.sombraluz.cenizaambar3d.debug` |
| versionCode / versionName | 1 / 0.1.0 | 1 / 0.1.0 |
| minSdk / targetSdk | 24 / 36 | 24 / 36 |
| ABI | arm64-v8a | arm64-v8a |
| Permisos | `VIBRATE`, `WAKE_LOCK` | `VIBRATE`, `WAKE_LOCK` |

**Contenido de la APK release**

- 10 clips de voz (`.mp3str`), 5 pistas de música y 26 efectos (`.sample`).
- 129 escenas de modelos importados (`.scn`) y 32 texturas (`.ctex`).
- 5 fuentes (`.fontdata`) y 7 textos de licencia: 4 CC0 de Kenney y 3 OFL de fuentes.
- Los dos JSON de datos (`cutscenes.json` y `dialogues.json`) y 21 scripts compilados (`.gdc`).
- `lib/arm64-v8a/libgodot_android.so` y `libc++_shared.so`.
- Sin `tests/`, `tools/`, `build/`, keystores ni `*.md`; 562 entradas en total.

El exportador intentó después un `adb install` automático y registró
`cannot connect to daemon at tcp:5037` porque no hay dispositivo conectado; no afecta al
paquete. **No se instalaron ni ejecutaron las APK en Android**, así que la instalación, el
arranque, el tacto, el audio, el render GL Compatibility y el rendimiento siguen sin
verificarse.

## 7. Lo que no se ha verificado

- Instalación, arranque y ciclo de vida en un dispositivo Android real.
- Táctil real, multitáctil, botones, joystick, arrastre de cámara y safe areas/notch.
- Audio real, latencia, mezcla de buses y reproducción de los 10 MP3.
- Render **GL Compatibility** en hardware, sombras, niebla, transparencias y partículas.
- Rendimiento, memoria, batería y estabilidad en gama baja/media.
- Vibración del dispositivo.
- Mando físico y teclado/ratón fuera del escritorio.
- Partida manual completa, equilibrio de dificultad y duración.
- Condiciones de redistribución comercial de la voz sintética de `edge-tts`.

## 8. Relación con la release 2D

- La release 2D **1.1.0** permanece intacta en `/home/container/sigmax-revival/game`:
  commit `3b6f857`, tag `v1.1.0`, árbol de trabajo limpio.
- La versión 3D es un proyecto separado con paquete, versión, guardado y APK propios.
- El código 3D se publica en <https://github.com/Neveloopp/ceniza-de-ambar-3d>; la release
  `v0.1.0` incluye las APK release y debug.
- No se modificó ningún archivo de `game/` durante esta verificación.

## 9. Conclusión

La demo 3D es coherente y jugable **hasta donde se puede comprobar en headless**: el flujo
completo, los datos, los recursos, el guardado, la corrupción del guardado, la exportación y la
firma pasan. Queda pendiente la validación en Android real, especialmente tacto, audio, render
GL Compatibility y rendimiento. No debe presentarse como “probada en móvil”. Se publica como
**pre-release de prototipo** con estas limitaciones explícitas.
