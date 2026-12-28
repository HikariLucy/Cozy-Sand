# Cozy Sand — Estado del Proyecto (`STATUS.md`)

**Última actualización:** 2026-12-28  
**Repositorio oficial:** https://github.com/HikariLucy/Cozy-Sand  
**Rama activa:** `feat/m2-vehicle-puzzle` (creada desde `feat/m1-granular-physics` en `a0c17c8`)  
**PRs en borrador:** PR #1 (`feat/m0-foundation` → `main`, aprobado sin merge) | PR #2 (`feat/m1-granular-physics` → `feat/m0-foundation`, aprobado sin merge) | PR #3 (`feat/m2-vehicle-puzzle` → `feat/m1-granular-physics`, en curso)

---

## 1. Hito actual y progreso

| Campo | Valor |
| :--- | :--- |
| **Hito actual** | **M2 — Vehicle Puzzle Engine & Playable Vertical Slice ("Cozy Sand Summer")** |
| **Estado del hito** | **En desarrollo activo (247/247 tests y benchmark activo completados)** |
| **Porcentaje estimado de avance (M2)** | **75%** (motor M2, escena jugable, menú principal, 247/247 aserciones headless y benchmarks de partida activa listos; faltan capturas/videos, APK M2 y reporte final) |
| **Motor verificado** | Godot `4.8.stable.official.6b1d9928d` (`gl_compatibility`) |

---

## 2. Funcionalidades implementadas

### M0 & M1 (aprobados como base)
- Documentación fundacional, motor granular 2D determinista con dirty chunks `16×16`, shader GPU `Dual-R8`, extracción selectiva por color sin túneles, `151/151` pruebas headless y prueba física M1 en Xiaomi `24115RA8EG`.

### M2 (en progreso)
- **Identidad visual "Cozy Sand Summer" (`scripts/core/app_config.gd`):** paleta veraniega vibrante y controles táctiles 3D con bisel y sombra suave.
- **Camila — 3 ilustraciones originales (`assets/textures/camila/`):** `camila_beach_hero.jpg` (playa y castillo de arena), `camila_victory.jpg` (celebración alegre) y `camila_defeat.jpg` (expresión comprensiva). Nota honesta: no se encontró localmente ningún modelo original de Dantopia, por lo que se crearon ilustraciones originales consistentes basadas en la descripción autorizada.
- **Vehículos 3D estilizados (`scripts/vehicles/stylized_vehicle_3d.gd`, `scripts/vehicles/vehicle_spec.gd`):** Auto pequeño, Minibús y Bus largo con parachoques, ventanas, espejos, faros, ruedas con tapacubos, flecha superior, soporte de **8 orientaciones** (N/NE/E/SE/S/SW/W/NW) y montículo 3D de arena creciente en el techo durante la recolección.
- **Detección robusta y motor de sesión (`scripts/vehicles/vehicle_blocker.gd`, `scripts/gameplay/puzzle_session.gd`):** colisión barrida 2D SAT sobre OBB completos en las 8 orientaciones, reserva atómica de 5 espacios de estación, rutas sin teletransporte por carretera perimetral, activación de extracción únicamente al llegar a la estación, victoria exacta (`0` granos) y derrota real por bloqueo sin falsos positivos.
- **5 niveles originales verificados (`scripts/sand/sand_artwork_generator.gd`, `scripts/levels/level_catalog.gd`, `tools/verify_levels.gd`):**
  1. *Fresa de Verano* (10 vehículos, 7.861 granos) — `[WIN OK]` 478 ticks + `[DEFEAT TRAP OK]`
  2. *Helado Arcoíris* (14 vehículos, 7.890 granos) — `[WIN OK]` 579 ticks + `[DEFEAT TRAP OK]`
  3. *Gatito Playero* (18 vehículos, 7.886 granos) — `[WIN OK]` 834 ticks + `[DEFEAT TRAP OK]`
  4. *Castillo de Arena* (24 vehículos, 7.873 granos) — `[WIN OK]` 825 ticks + `[DEFEAT TRAP OK]`
  5. *Cerezas de Camila* (30 vehículos, 7.861 granos) — `[WIN OK]` 1.303 ticks + `[DEFEAT TRAP OK]`
- **Audio procedural y persistencia offline (`scripts/core/sound_fx.gd`, `scripts/persistence/save_manager.gd`):** efectos táctiles sintetizados en PCM WAV en memoria + vibración + guardado JSON local 100% offline.
- **Escena jugable vertical completa (`scenes/gameplay/game_level.tscn`, `scripts/gameplay/game_level.gd`):** cuadro superior de madera con arena GPU Dual-R8, barra de progreso y controles compactos; `SubViewport` 3D tropical unificado (océano turquesa, playa dorada, palmeras 3D, sombrillas, carretera perimetral, estación de 5 bahías con indicadores flotantes y estacionamiento irregular); chorros decorativos de arena cayendo hacia el vehículo recolector; overlays de Victoria y Derrota con Camila y recuerdo de la ilustración; modal de Ajustes.
- **Menú Principal "Cozy Sand Summer" (`scenes/main/main.tscn`, `scripts/core/main_menu.gd`):** presentación tropical con Camila como protagonista, botón principal Jugar/Continuar, selector de los 5 niveles con estado de desbloqueo/completado, modal de Ajustes y acceso discreto `Dev` separado para laboratorios M0/M1.

---

## 3. Pruebas y verificación actual

- **Suite automatizada headless (`tests/run_tests.gd`):** **247/247 aserciones aprobadas (`0` fallos)** — conserva las 151 aserciones de M0/M1 y añade **96 aserciones M2** (`TestM2Puzzle`: dimensiones, 8 orientaciones, bloqueos SAT cardinales/diagonales/barridos, bus largo, picking OBB táctil, reservas atómicas 5 espacios, concurrencia, espera de color, extracción selectiva, capacidades exactas, liberación de espacios, derrota real sin falsos positivos, victoria exacta, reinicio determinista, persistencia `SaveManager`, ejecución real de los 5 niveles y validación offline).
- **Benchmark de partida activa (`tools/benchmark_m2_gameplay.tscn`, Windows 11 / Ryzen 7 3700U / Radeon RX Vega 10 OpenGL 3.3 Compatibility — NO Android):**
  - Nivel 1 (10 vehículos, arena activa + sombras + chorros + UI): `avg=32,28 ms` (`31,0 FPS`), `P95=50,59 ms`, `sim=5,60 ms`, `gpu_sync=0,08 ms`, `66,5 MB`.
  - Nivel 3 (18 vehículos): `avg=28,88 ms` (`34,6 FPS`), `P95=50,11 ms`, `sim=4,71 ms`, `gpu_sync=0,06 ms`, `69,0 MB`.
  - Nivel 5 (30 vehículos): `avg=32,29 ms` (`31,0 FPS`), `P95=50,01 ms`, `sim=4,29 ms`, `gpu_sync=0,07 ms`, `72,9 MB`.

---

## 4. Estado Android

- **M1 (referencia):** APK `0.2.0-m1` verificada físicamente en Xiaomi `24115RA8EG`.
- **M2:** Compilación de `build/android/cozy-sand-m2-debug.apk` pendiente del cierre de escenas jugables. La validación física en dispositivo queda marcada como **pendiente** (propietario en terreno).

---

## 5. Próximos pasos inmediatos

1. Construir la escena jugable vertical completa (`scenes/gameplay/game_level.tscn` + `scripts/gameplay/game_level.gd`) con ambientación tropical 3D, estación de 5 espacios, chorros de arena, overlays de Camila (victoria/derrota) y ajustes.
2. Renovar el menú principal (`scenes/main/main.tscn` + `scripts/core/main_menu.gd`) hacia "Cozy Sand Summer" moviendo los laboratorios M0/M1 a un menú Dev discreto.
3. Añadir suite de pruebas M2, benchmarks de partida activa, capturas + 2 videos reales (victoria y derrota), exportar APK debug M2 y entregar `docs/reports/M2.md`.
