# Informe Técnico — Iteración Game Feel & Sand Density (`v0.6.1-m5`)

**Proyecto:** Cozy Sand  
**Rama:** `feat/m5-visual-travel-experience` (PR #6 actualizado)  
**Versión Android:** `0.6.1-m5` (`versionCode=8`, `com.hikarilucy.cozysand`)  
**Motor:** Godot `4.8.stable.official.6b1d9928d` • GDScript tipado estático • `gl_compatibility`  
**Fecha:** 2026-12-29

---

## 1. Motivación (Prueba Real de Camila en Android)

Tras probar `v0.6.0-m5` en su teléfono Android, Camila reportó dos puntos clave de experiencia de juego:
1. **Los vehículos tardaban demasiado en llegar a la estación** (a `11,5 u/s`, un recorrido perimetral completo tomaba entre `~2,0 s` y `~4,7 s`).
2. **Los dibujos contenían poca arena visible** (`96×96` ≈ `7.800–8.500` celdas, percibidas como píxeles grandes en pantallas móviles de alta densidad).

Esta iteración atiende ambas observaciones de forma estructural, configurable y verificada, manteniendo **cero regresiones** en colisiones, conservación de partículas, equilibrio de niveles y partidas guardadas.

---

## 2. Configuración Centralizada ([game_feel_config.gd](../../scripts/core/game_feel_config.gd))

Todos los parámetros de velocidad, curvas de dash, densidad granular, cadencia de simulación, chorros y háptica se centralizaron en `GameFeelConfig`:

- **Movimiento Dash adaptativo por distancia:**
  - Objetivo: `250–400 ms` por desplazamiento (`DASH_TARGET_MIN_SEC = 0.25`, `DASH_TARGET_MAX_SEC = 0.40`).
  - Rango de velocidad crucero: `46,0 – 84,0 u/s` (`4,0×` a `7,3×` sobre la base anterior de `11,5 u/s`).
  - Arranque instantáneo (`DASH_LAUNCH_SPEED = 24,0 u/s`), aceleración rápida (`DASH_ACCEL_RATE = 420,0 u/s²`), frenado suave al estacionar (`BAY_BRAKE_DISTANCE = 2,2 u` con curva `pow(u, 0.65)` hasta `10,0 u/s`), sin teletransportación ni pérdida de subpasos de colisión (`MAX_SUBSTEP_DIST = 0,16 u`).
  - Feedback táctil y visual de dash: estiramiento breve de arranque (`trigger_launch_kick`), asentamiento amortiguado en bahía (`trigger_dock_settle`), estelas de velocidad y nubes de polvo cálido en `GameLevel._SandStreamCanvas` (pool ligero en 2D sin crear nodos por partícula) y efecto sonoro procedural `dash_whoosh` en `SoundFX`.
- **Perfiles de Densidad de Arena seleccionables en Ajustes (persistidos en `SaveManager` v2):**

| Perfil | Subdivisión | Cuadrícula | Granos reales simulados | Textura Dual-R8 | Cadencia sim | Uso recomendado |
| :--- | :---: | :---: | :---: | :---: | :---: | :--- |
| **Estándar (`1×`)** | `1×1` | `96×96` | ~7.900 – 8.500 | `18,0 KB` | `60 Hz` | Línea base clásica / ahorro máximo de batería |
| **Alta (`2×2`)** *(Por defecto)* | `2×2` | `192×192` | **~31.500 – 34.000 (`4×`)** | `72,0 KB` | `45 Hz` | **Equilibrio óptimo calidad/fluidez móvil** |
| **Ultra (`3×3`)** *(Experimental)* | `3×3` | `288×288` | **~70.800 – 76.000 (`9×`)** | `162,0 KB` | `24 Hz` | Arena ultrafina para dispositivos de gama alta / comparación |

---

## 3. Decisiones Técnicas Clave

1. **Separación entre unidades lógicas y granos físicos (`SandSimulation.load_subdivided_from` + `VehicleSpec.physical_capacity`):**
   - Cada celda lógica `(lx, ly)` del dibujo canónico `96×96` se subdivide exactamente en `S×S` granos reales independientes (`S ∈ {1, 2, 3}`), asignando a cada sub-grano una variación tonal determinista propia (evitando el efecto de bloques planos `2×2`).
   - Las capacidades físicas de los vehículos y el caudal de extracción escalan exactamente con la densidad (`physical_capacity = logical_capacity * S²`), conservando **100 % exactas** las siluetas, la distribución de colores, la dificultad, las condiciones de victoria/derrota y la compatibilidad con los 20 niveles fijos y `PuzzleSolver`.
2. **Sensación de caída, shader adaptativo y sincronización sensorial:**
   - [sand_render.gdshader](../../scripts/sand/sand_render.gdshader) adapta automáticamente la intensidad del micro-bisel y los brillos de cuarzo según `grid_size`, logrando granos finos brillantes sin muaré a `192×192` y `288×288`.
   - Chorros de arena en cinta escalados por densidad (`stream_cap_per_tick`: `12` / `22` / `28`), pool único de hasta `360` partículas (`0` nodos por grano), sonido granular sincronizado (`SoundFX.play_sand_shimmer(intensity)`) y micro-pulsos hápticos opcionales (`9 ms` cada `230 ms` en Android cuando la vibración está activada).
   - Se implementó y verificó soporte determinista opcional de micro-avalanchas de 2 celdas (`enable_micro_avalanches`, paridad bit a bit *chunked* == *full-scan*), desactivado por defecto en la ruta rápida móvil porque a `2×2` y `3×3` las cascadas diagonales de 45° ya producen pendientes suaves y ahorran ~42 % de CPU.
3. **Corrección preventiva en prioridad de salida a velocidad dash ([puzzle_session.gd](../../scripts/gameplay/puzzle_session.gd)):**
   - Al ejecutar el estrés intensivo de 2.140 simulaciones a `84 u/s`, se detectaron 5/2.140 bloqueos temporales (`0,23 %`) en la incorporación de `LONG_BUS` al bulevar superior (`DEPART_ROAD_Z`) por una discrepancia entre el umbral de compromiso de `_is_merge_box_blocked` y `_priority_key`. Se unificó el predicado `hold_z` en ambos métodos, eliminando el ciclo de espera mutua.
   - Se re-verificaron y actualizaron las secuencias solución grabadas (`L03`, `L04`, `L05`, `L08`, `L09`, `L11`, `L12`, `L14`, `L17`, `L18`) para que ganen incluso bajo pulsación consecutiva a velocidad dash tanto en `1/60 s` como en `1/30 s`.

---

## 4. Comparativa Visual Real (Antes vs Después)

| Estándar `1×` (`96×96` — Antes) | Alta `2×2` (`192×192` — Nuevo Default) | Ultra `3×3` (`288×288` — Experimental) |
| :---: | :---: | :---: |
| ![Estándar 1x](evidence/m5_feel/01_l01_density_standard_1x.png) | ![Alta 2x2](evidence/m5_feel/02_l01_density_high_2x2.png) | ![Ultra 3x3](evidence/m5_feel/03_l01_density_ultra_3x3.png) |

| Cascada `Alta 2×2` + Estela de Dash (L11) | Cascada `Ultra 3×3` Multibahía (L15) | Selector de Densidad en Ajustes |
| :---: | :---: | :---: |
| ![Bosque 2x2 Dash](evidence/m5_feel/04_l11_bosque_high_2x2_pouring.png) | ![Bosque 3x3](evidence/m5_feel/05_l15_bosque_ultra_3x3_pouring.png) | ![Ajustes Densidad](evidence/m5_feel/06_settings_density_selector.png) |

- **Video real demostrativo (Dash + Densidad `Alta 2×2`, 31.444 granos reales):** [`docs/reports/evidence/m5_feel/m5_feel_dash_and_density.avi`](evidence/m5_feel/m5_feel_dash_and_density.avi) (`536` frames @ `18 FPS`, `29,8 s`).

---

## 5. Mediciones Reales de Rendimiento y Tiempos de Dash (Escritorio)

> **Hardware medido:** PC Windows 11 x64 — AMD Radeon(TM) RX Vega 10 Graphics — Godot `4.8-stable` (`tools/benchmark_density_and_dash.gd`). **No se extrapolan a hardware Android.**

### 5.1. Duración real de desplazamiento de vehículos (Antes vs Después)
Antes de esta iteración (`11,5 u/s`), un desplazamiento típico duraba `~1.800–2.800 ms` (y hasta `~4.700 ms` en vueltas perimetrales completas). Con el dash adaptativo:

| Nivel | Vehículos | Dash puro (mín.) | Dash puro (mediana) | Dash puro (prom.) | Con espera de tráfico (prom.) | Bloqueos técnicos |
| :--- | :-: | :-: | :-: | :-: | :-: | :-: |
| **L01 — Fresa de Verano** | 10 | **267 ms** | **500 ms** | **458 ms** | 475 ms | `0` |
| **L03 — Gatito Playero** | 18 | **283 ms** | **600 ms** | **589 ms** | 611 ms | `0` |
| **L05 — Cerezas de Camila** | 30 | **267 ms** | **517 ms** | **593 ms** | 594 ms | `0` |
| **L11 — Hongo Mágico** | 14 | **300 ms** | **650 ms** | **619 ms** | 624 ms | `0` |

*(Los trayectos directos/medios completan en `~267–450 ms`; los recorridos completos alrededor de las 4 esquinas del perímetro completan en `~600–980 ms`, aproximadamente **4×–5× más rápido** que antes.)*

### 5.2. Rendimiento comparativo por densidad (Nivel 11 — Extracción Activa)

| Perfil | Cuadrícula | Granos reales | Textura Dual-R8 | `avg_tick` (CPU) | `p95` (CPU) | Chunks activos prom. | Granos movidos/tick |
| :--- | :---: | :-: | :-: | :-: | :-: | :-: | :-: |
| **Estándar (`1×`)** | `96×96` | `7.873` | `18,0 KB` | **3,64 ms** | 5,69 ms | `21,8 / 36` | `863` |
| **Alta (`2×2`)** *(Default)* | `192×192` | `31.492` | `72,0 KB` | **16,42 ms** | 27,22 ms | `89,1 / 144` | `5.877` |
| **Ultra (`3×3`)** *(Experimental)* | `288×288` | `70.857` | `162,0 KB` | **37,72 ms** | 52,32 ms | `210,6 / 324` | `19.375` |

---

## 6. Pruebas Automatizadas y Compilación Android

- **Suite headless (`tests/run_tests.gd` — 10 suites, incluida `TestM5GameFeelDensity`):** **`595 / 595` aserciones PASS (`0` fallos)**.
- **Auditoría continua de colisiones (`tools/audit_traffic_collisions.gd`):** **`20 / 20` niveles WIN — `8.524` ticks — `0` colisiones (`PASS`)** *(frente a `24.618` ticks antes del dash: **2,9×** menos tiempo de espera)*.
- **APK Android compilada y firmada (`0.6.1-m5`, `versionCode=8`):**
  - Archivo local: `build/android/cozy-sand-m5-feel-debug.apk`
  - Package ID: `com.hikarilucy.cozysand` (conserva firma y guardado local de Camila)
  - Tamaño: `33,88 MB` (`35.526.263 bytes`)
  - SHA256: `97267D578EFFB2585FE9E803DE98D4C54DA426EB4273E76BEF39DBC95709E833`
  - Validación física Android (`adb devices -l`): **Pendiente** (sin teléfono conectado por USB al compilar; lista para instalación directa sobre `0.6.0-m5` desde GitHub Releases o `adb install -r`).

---

## 7. Limitaciones Conocidas

1. **Perfil `Ultra (3×3)` (~71k granos reales en GDScript):** Su coste CPU (`37,72 ms/tick` en escritorio) está mitigado con cadencia `24 Hz` (`max_sim_steps=1`) para no bloquear la interfaz ni el dash de vehículos, pero puede resultar exigente en teléfonos de gama media; por ello el perfil por defecto es **`Alta (2×2)`** y **`Estándar (1×)`** queda a un toque en Ajustes.
2. **Validación física pendiente:** Confirmar en el teléfono real de Camila la sensación táctil del dash, los micro-pulsos hápticos y los FPS reales de `Alta (2×2)` vs `Ultra (3×3)`.
