# Cozy Sand — Informe Técnico y Visual: Living Worlds & Travel Journey (`v0.6.3-m5`)

**Fecha:** 2026-12-29  
**Rama:** `feat/m5-visual-travel-experience` (PR #6 en borrador, sobre base `v0.6.2-m5` commit `6193bae`)  
**Motor:** Godot `4.8.stable.official.6b1d9928d` (`gl_compatibility`, GDScript con tipado estático)  
**Versión Android:** `0.6.3-m5` (`versionCode=10`, `com.hikarilucy.cozysand`, 100 % offline, sin herramientas Dev)

---

## 1. Fase A — Investigación y Corrección de Errores Críticos (Prioridad 1)

### 1.1 Artefactos de líneas horizontales (`===`), columnas verticales (`| |`) y patrones artificiales en avalanchas

#### Diagnóstico científico reproducible (`tools/diagnose_sand_artifacts.gd`)
Se reprodujo el problema sobre los **Niveles 13 (*Búho*) y 20 (*Luna entre Árboles*)** en densidades **Estándar (`1×`)**, **Alta (`2×2`)** y **Ultra (`3×3`)** con 5 vehículos extrayendo simultáneamente, comparando *dirty chunks* vs barrido completo (*full scan*), micro-avalanchas activas vs desactivadas y salida directa de CPU (`CPU_RGBA8`) para aislar la capa exacta:

| Caso reproducido (`diagnose_sand_artifacts.gd`) | Antes (`v0.6.2-m5`) — Líneas horiz. | Antes — Costuras vert. | Después (`v0.6.3-m5`) — Líneas horiz. | Después — Costuras vert. |
| :--- | ---: | ---: | ---: | ---: |
| **L13 (`Estándar 1×`, `96×96`)** | `16` | `0` | **`0` (-100 %)** | **`0`** |
| **L13 (`Alta 2×2`, `192×192`, Chunked + Micro)** | `215` | `0` | **`0` (-100 %)** | **`0`** |
| **L13 (`Alta 2×2`, `192×192`, Full-Scan + Micro)** | `215` | `0` | **`0` (-100 %)** | **`0`** |
| **L13 (`Alta 2×2`, `192×192`, Chunked sin Micro)** | `239` | `0` | **`0` (-100 %)** | **`0`** |
| **L13 (`Ultra 3×3`, `288×288`)** | `422` | `0` | **`0` (-100 %)** | **`0`** |
| **L20 (`Estándar 1×`, `96×96`)** | `36` | `0` | **`0` (-100 %)** | **`0`** |
| **L20 (`Alta 2×2`, `192×192`)** | `311` | `0` | **`0` (-100 %)** | **`0`** |
| **L20 (`Ultra 3×3`, `288×288`)** | **`981`** | `0` | **`0` (-100 %)** | **`0`** |

#### Causas raíz demostradas (100 % en la simulación celular, NO en shaders, texturas ni chunks)
1. **Cizallamiento en franjas horizontales (`SandSimulation._step_gravity_*()`):** La dirección de barrido `left_to_right = ((y + tick_parity) & 1) == 0` invertía el sentido en cada fila adyacente, desplazando filas pares hacia un lado y filas impares hacia el opuesto cuando caía una columna o pendiente.
2. **Robo diagonal bajo columnas en caída libre (`can_left` / `can_right`):** Los desplazamientos diagonales hacia `(x ± 1, y + 1)` no verificaban despeje lateral (`c[idx ± 1] == CELL_EMPTY`), permitiendo que un grano adyacente robara el vacío debajo de una columna en movimiento y fracturara el dibujo en franjas horizontales alternas.
3. **Extracción tipo pistón rectangular y reparto 50/50 entre recolectores (`_step_collectors()`):** Extraer bloques contiguos rígidos alrededor de `pref_x` excavaba pozos verticales de paredes rectas.

#### Solución física aplicada (100 % conservativa, sin partículas falsas de ocultamiento)
- **Barrido coherente por tick (`left_to_right = (tick_parity == 0)`):** Misma dirección horizontal en todas las filas del tick, alternando cada tick (`0` sesgo direccional, `0` cizallamiento fila-a-fila).
- **Regla física de despeje lateral:** `can_left` exige `c[idx - 1] == CELL_EMPTY and c[below_idx - 1] == CELL_EMPTY` (y simétricamente `can_right`), manteniendo paridad bit-a-bit exacta entre *dirty chunks* y *full scan*.
- **Embudo orgánico en dos pases + prioridad de completado (`_step_collectors()`):** El primer pase extrae en un perfil suavemente escalonado centrado en `pref_x` (generando valles curvos tipo reloj de arena), el segundo pase completa exactamente el presupuesto por tick para preservar balance/dificultad, y entre vehículos del mismo color se prioriza completar primero el vehículo más lleno para liberar su bahía limpiamente.

| Evidencia Física Antes (`v0.6.2-m5`) | Evidencia Física Después (`v0.6.3-m5`) |
| :---: | :---: |
| ![L13 Antes](evidence/m5_phase_a_diag/before/diag_L13_high_BASELINE_chunked_micro.png) | ![L13 Después](evidence/m5_phase_a_diag/diag_L13_high_BASELINE_chunked_micro.png) |
| ![L20 Ultra Antes](evidence/m5_phase_a_diag/before/diag_L20_ultra_BASELINE_chunked_micro.png) | ![L20 Ultra Después](evidence/m5_phase_a_diag/diag_L20_ultra_BASELINE_chunked_micro.png) |

---

### 1.2 Sonido granular infinito tras ganar, ciclo completo de transferencia y gestión explícita de audio

- **Causa raíz real del sonido infinito:** En `GameLevel._process()`, cuando `PuzzleSession` cambiaba a `VICTORY` (o `paused = true`), `session.update()` dejaba de llamar a `sim.step()`, dejando `sim.last_extraction_events` lleno indefinidamente con los últimos granos extraídos; así `_spawn_sand_streams()` ejecutaba `sfx.play_sand_shimmer()` en cada fotograma para siempre.
- **Correcciones estructurales implementadas:**
  1. **Consumo atómico de eventos (`SandSimulation.consume_extraction_events()`):** Vacía `last_extraction_events` en el acto al leerlo, imposibilitando reproducir ticks caducados.
  2. **Máquina explícita de estados de audio (`SoundFX.AudioState`):** `MENU`, `PLAYING`, `PAUSED`, `VICTORY`, `DEFEAT` y `TRANSITION` con canal dedicado `_sand_player`. Cualquier salida de `PLAYING` (ganar, perder, pausar, ajustes, reiniciar, ir al mapa o salir de escena en `_exit_tree()`) detiene inmediatamente `_sand_player` y bloquea por diseño `play_sand_shimmer()`.
  3. **Ciclo completo extracción → transferencia → salida de vehículos → victoria (`PuzzleSession._step_victory_wrapup()`):** Al agotarse el último grano (`sim.total_particles == 0`), emite inmediatamente `"sand_depleted"` (silenciando el sonido granular), entra en `is_finishing_victory`, espera el asentamiento de transferencia (`0,30 s` + fin de granos visuales en vuelo en `_stream_overlay.has_active_sand_grains()`), despacha la salida final de los vehículos en estación y **solo entonces** declara `VICTORY` y muestra la ceremonia correspondiente.

---

## 2. Fase B — Prototipo Artístico en Pixel Art (Playa de las Cerezas & Bosque de las Luciérnagas)

Siguiendo la directriz de validar primero mediante prototipo antes de sustituir permanentemente la dirección artística 3D, se implementó un **prototipo jugable completo y original en Pixel Art Cozy** (`scripts/pixelart/pixel_art_sprites.gd` + `scripts/pixelart/pixel_playfield_view.gd`), **activable en vivo desde Ajustes (*Estilo Visual: Miniatura 3D | Pixel Art (Prototipo)*)** y persistido en `SaveManager`:

- **Vehículos direccionales originales en pixel art (`PixelArtSprites`):** `SMALL_CAR` (`16×24`), `MINIBUS` (`18×34`) y `LONG_BUS` (`20×46`) con contornos cálidos, sombreado 3/4, ruedas, parabrisas, faros, flechas direccionales nítidas de alto contraste, correspondencia exacta con `SandColorPalette`, soporte completo de 8 orientaciones y llenado visible de carga granular (`0..4`).
- **Escenarios y props animados integrados al paisaje:**
  - *Playa de las Cerezas:* Océano turquesa con olas animadas, palmeras meciéndose, sombrillas rayadas, castillo de arena con banderín ondeante, estrellas de mar y conchas, muelle de madera de 5 bahías con faroles activos.
  - *Bosque de las Luciérnagas:* Claro musgoso nocturno, pinos animados, hongos mágicos brillantes, faroles cálidos de madera, rocas con musgo y luciérnagas flotantes.
- **Independencia total de capas:** La simulación granular de alta densidad (`Alta 2×2` ~32k / `Ultra 3×3` ~71k) opera de forma 100 % independiente de la escala de píxeles de los sprites, y las **postales ilustradas de Camila se conservan intactas en alta resolución** (sin pixelización automática).

### Comparativa Directa: Estilo Actual (Miniatura 3D) vs. Prototipo Pixel Art Cozy

| Destino / Escena | Estilo Actual (`Miniatura 3D`) | Nuevo Prototipo (`Pixel Art Cozy`) |
| :--- | :---: | :---: |
| **Playa de las Cerezas (Nivel 1)** | ![Playa 3D](evidence/m5_living_worlds/01_phase_b_beach_3d_current.png) | ![Playa Pixel Art](evidence/m5_living_worlds/02_phase_b_beach_pixel_prototype.png) |
| **Bosque de las Luciérnagas (Nivel 11 en vivo)** | ![Bosque 3D](evidence/m5_living_worlds/03_phase_b_forest_3d_current.png) | ![Bosque Pixel Art](evidence/m5_living_worlds/04_phase_b_forest_pixel_prototype.png) |

| Nivel 13 (*Búho*, Pixel Art + Arena `2×2` sin líneas) | Nivel 20 (*Luna*, Pixel Art + Arena `2×2` sin líneas) | Selector en Ajustes (sin botones Dev) |
| :---: | :---: | :---: |
| ![L13 Smooth](evidence/m5_living_worlds/05_phase_a_l13_buho_smooth_sand.png) | ![L20 Smooth](evidence/m5_living_worlds/06_phase_a_l20_luna_smooth_sand.png) | ![Ajustes Estilo](evidence/m5_living_worlds/11_settings_visual_style_toggle.png) |

---

## 3. Fase C — Mapa Visual Navegable del Viaje (Flujo Continuo)

Implementado en [`scripts/ui/travel_map_overlay.gd`](../../scripts/ui/travel_map_overlay.gd) (`TravelMapOverlay`), reemplazando la lista plana de destinos tanto desde el Menú Principal como directamente desde Victoria, Pausa y Derrota (sin obligar a volver al menú):

- **Regiones diferenciadas continuas:** *Playa de las Cerezas* (Niveles `1–10`, costa animada con olas y palmeras), transición boscosa hacia *Bosque de las Luciérnagas* (Niveles `11–20`, pinos, faroles, hongos y luciérnagas) y horizonte de *Próximos Destinos* (`3–10`, Niveles `21–100`) claramente marcados como *Próximamente*.
- **Avatar chibi animado de Camila (`PixelArtSprites.get_camila_chibi_sprite`):** Representa a Camila (moño pelirrojo y vestido negro con cerezas) sobre su nivel actual y **camina/salta a lo largo del sendero** tras completar cada nivel.
- **Estados claros y sellos coleccionables:** Estrellas doradas en niveles completados, pulso activo en el siguiente nivel, candados en bloqueados y medallones interactivos de postal en niveles `5, 10, 15, 20`.

| Mapa del Viaje — Playa de las Cerezas | Mapa del Viaje — Bosque de las Luciérnagas (Camila caminando) |
| :---: | :---: |
| ![Mapa Playa](evidence/m5_living_worlds/07_phase_c_travel_map_beach.png) | ![Mapa Bosque](evidence/m5_living_worlds/08_phase_c_travel_map_forest.png) |

---

## 4. Fase D — Ceremonia de Revelación de Postales y Álbum de Viaje

- **Ceremonia a gran tamaño (`scripts/ui/postcard_reveal_modal.gd` — `PostcardRevealModal`):**
  - Se dispara automáticamente al desbloquear por primera vez una postal de hito (Niveles `5, 10, 15, 20`, **estrictamente idempotente**, sin duplicados al repetir niveles).
  - Muestra la ilustración original de Camila en gran formato sin pixelizar, con rayos dorados, sello postal de destino/nivel, título del recuerdo, descripción narrativa, **sin temporizador** y botón manual **`Guardar en el Diario`** que anima el plegado hacia la insignia del álbum antes de continuar.
- **Distinción explícita de recompensas:** (1) *Recuerdo del Nivel* (miniatura granular del puzle completado), (2) *Postal del Viaje* (ilustración coleccionable en niveles 5/10/15/20) y (3) *Distintivo de Destino* (sello de capítulo en niveles 10 y 20).
- **Diario rediseñado como Álbum de Recuerdos (`main_menu.gd`):** Estante visual de distintivos de capítulo, fotografías montadas en marco polaroid con matasellos y botón *"Observar en Grande"*, más sobres sellados de misterio para postales pendientes (eliminando el cuadro administrativo de estadísticas).

| Ceremonia de Revelación de Postal (Sin límite de tiempo) | Álbum de Recuerdos de Camila |
| :---: | :---: |
| ![Ceremonia Postal](evidence/m5_living_worlds/09_phase_d_postcard_reveal_ceremony.png) | ![Álbum Diario](evidence/m5_living_worlds/10_phase_d_scrapbook_album_diary.png) |

---

## 5. Fase E — Validación, Video Comparativo, Rendimiento y APK (`0.6.3-m5`)

### 5.1 Pruebas Automatizadas y Auditoría de Tráfico
- **Suite completa (`tests/run_tests.gd`):** **`727 / 727` aserciones PASS (`0` fallos, `0` errores)** en **12 suites**, incluyendo la nueva **`TestM5LivingWorlds` (`53` aserciones)** que cubre cero líneas horizontales en L13/L20, ciclo completo de transferencia antes de Victoria, máquina de estados de audio `SoundFX`, sprites Pixel Art, Mapa del Viaje con caminata de Camila e idempotencia/confirmación manual de postales.
- **Auditoría continua de colisiones (`tools/audit_traffic_collisions.gd`):** **`20 / 20` niveles WIN — `8.743` ticks auditados — `0` colisiones (`STATUS: PASS`)**.

### 5.2 Video Real Comparativo
- **Archivo:** [`docs/reports/evidence/m5_living_worlds/m5_living_worlds_comparison.avi`](evidence/m5_living_worlds/m5_living_worlds_comparison.avi) (`19,18 MB`, `450×800`, `18 FPS`, `336` fotogramas, `18,7 s`).
- **Recorrido:** Mapa del Viaje con Camila caminando (`4 → 5`) → Playa L01 en `Miniatura 3D` → cambio en vivo a `Prototipo Pixel Art` → Bosque L13 (*Búho*) con 5 vehículos y arena `2×2` sin artefactos → Ceremonia de revelación de postal con guardado animado al Diario.

### 5.3 Rendimiento Real en Escritorio *(No extrapolado a Android)*
> **Hardware exacto medido:** Windows 11 x64 • GPU integrada **AMD Radeon(TM) RX Vega 10 Graphics** • OpenGL 3.3 Compatibility (`gl_compatibility`) • `450×800` • Script `tools/benchmark_m5_living_worlds.gd`.

| Escenario medido (`benchmark_m5_living_worlds.gd`) | Promedio (`ms`) | P95 (`ms`) | Máximo (`ms`) | FPS est. |
| :--- | ---: | ---: | ---: | ---: |
| **L13 `Miniatura 3D` \| `Alta 2×2` — Fotograma completo** | `51,29 ms` | `97,14 ms` | `149,12 ms` | `~19,5 FPS` |
| **L13 `Miniatura 3D` \| `Alta 2×2` — Tick Simulación** | `15,79 ms` | `36,26 ms` | `42,02 ms` | `~63,3 Hz` |
| **L13 `Pixel Art Proto` \| `Alta 2×2` — Fotograma completo** | `50,97 ms` | **`83,00 ms` (-14,6 %)** | **`117,14 ms` (-21,4 %)** | `~19,6 FPS` |
| **L13 `Pixel Art Proto` \| `Alta 2×2` — Tick Simulación** | `15,33 ms` | `28,09 ms` | `36,74 ms` | `~65,2 Hz` |
| **L13 `Pixel Art Proto` \| `Ultra 3×3` — Fotograma completo** | `53,61 ms` | `84,07 ms` | `100,91 ms` | `~18,7 FPS` |
| **L13 `Pixel Art Proto` \| `Ultra 3×3` — Tick Simulación** | `23,98 ms` | `49,21 ms` | `58,45 ms` | `~41,7 Hz` |
| **Ceremonia Revelación Postal (Sunburst + Foto HD)** | `45,38 ms` | `87,48 ms` | `100,12 ms` | `~22,0 FPS` |
| **Mapa del Viaje Navegable (Camila animada + props)** | `27,92 ms` | `34,54 ms` | `90,37 ms` | `~35,8 FPS` |

### 5.4 Compilación Android (`0.6.3-m5`) y Limitaciones Conocidas
- **APK local (no versionada en Git):** `build/android/cozy-sand-m5-living-worlds-debug.apk`
- **Package ID / Versión:** `com.hikarilucy.cozysand` • **`0.6.3-m5` (`versionCode=10`)** • misma firma debug -> actualización directa con `adb install -r` conservando partidas, postales, ajustes y densidad.
- **Tamaño:** `33,98 MB` (`35.625.818` bytes; `+60 KB` sobre `v0.6.2-m5`).
- **SHA256:** `6148073562B750D6EFA9BE514F31115C328BB867B5A0086890E99B6AA19C3506`
- **Validación física Android:** **Pendiente** (`adb devices -l` no detectó ningún dispositivo conectado durante la compilación).
- **Limitaciones conocidas:**
  1. Falta validación física en el teléfono Android de Jesús/Camila para comprobar en vivo la ausencia de líneas/sonido infinito y decidir si el **Prototipo Pixel Art** pasa a ser el estilo principal para los futuros destinos `3–10` o si se mantiene la selección dual.
  2. La banda sonora relajante y el banco ASMR completo corresponden al siguiente hito (**M6**).
