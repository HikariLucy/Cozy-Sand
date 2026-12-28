# Cozy Sand — Estado del Proyecto (`STATUS.md`)

**Última actualización:** 2026-12-28  
**Repositorio oficial:** https://github.com/HikariLucy/Cozy-Sand  
**Rama activa:** `feat/m1-granular-physics` (creada desde `feat/m0-foundation` en `379d956`)  
**PRs en borrador:** PR #1 (`feat/m0-foundation` → `main`, aprobado y sin merge automático) | PR #2 (`feat/m1-granular-physics` → `feat/m0-foundation`)  

---

## 1. Hito actual y progreso

| Campo | Valor |
| :--- | :--- |
| **Hito actual** | **M1 — Granular Physics Engine** |
| **Estado del hito** | **Completado — En espera de auditoría de ChatGPT (no iniciar M2 todavía)** |
| **Porcentaje estimado de avance (M1)** | **100%** (M1.1–M1.8 completados, probados en headless y en dispositivo Android físico Xiaomi `24115RA8EG`) |
| **Motor verificado** | Godot `4.8.stable.official.6b1d9928d` (`gl_compatibility`) |

---

## 2. Funcionalidades implementadas

### M0 (aprobado como base)
- Documentación fundacional (`AGENTS.md`, `README.md`, `docs/*`), proyecto Godot 4 `720×1280`, laboratorios M0.3/M0.4/Combinado, `60/60` pruebas headless, evidencia visual/video y preset Android debug.

### M1 (completado — en auditoría)
- **M1.1 — Motor granular optimizado (`scripts/sand/sand_simulation.gd`):** dirty chunks `16×16` (evaluados `8×8`/`16×16`/`32×32`), suspensión/reactivación automática, paridad bit a bit con barrido completo, PRNG sin estado `(x, y, tick, seed)`, semántica local cero-CoW, contador `state_revision` y contabilidad exacta por color/matiz.
- **M1.2 — Renderizado GPU Shader (`scripts/sand/sand_render.gdshader`, `scripts/sand/sand_renderer.gd`):** shader `CanvasItem` compatible con `gl_compatibility` / Android OpenGL ES 3.0 en modo `GPU_DUAL_R8` (cero bucle CPU por píxel, paleta `256×1` RGBA8, filtrado `nearest`, contrato de solo lectura), más modos comparativos `GPU_RG8` y `CPU_RGBA8`.
- **M1.3 — Física visual gradual y 3 ilustraciones originales (`scripts/sand/sand_artwork_generator.gd`):** **Cupcake Pastel**, **Flor con Hojas** y **Gatito Dormido**, intactas antes de interactuar (`hold_until_extraction`), superficie de extracción plana de ancho completo sin esquinas muertas y controles independientes de velocidad, gravedad y caudal.
- **M1.4 — Extracción selectiva por color (`scripts/sand/sand_collector.gd`):** contrato desacoplado multi-recolector, extracción estricta por color y superficie física `region_y` (cero túneles entre capas, respeto exacto de capacidad, consumo lógico único y estado `WAITING_FOR_COLOR`).
- **M1.5 — Laboratorio visual de recolección (`scripts/sand/granular_playground.gd`, `scripts/ui/perf_overlay.gd`):** selector de 3 ilustraciones y 3 resoluciones, 5 recolectores de prueba con barras y activación individual, chorros visuales decorativos, presets `Lenta`/`Normal`/`Rápida`, comparador `M1 GPU` vs `M0 CPU` y HUD ocultable.
- **M1.7 — Corrección real de orientación Android:** corregido `display/window/handheld/orientation=1` en `project.godot` tras prueba física en Xiaomi Android 16.

---

## 3. Pruebas y benchmarks

- **Suite automatizada headless (`tests/run_tests.gd`):** **151/151 aserciones aprobadas (`0` fallos)** en Godot `4.8-stable` (`TestProjectBoot`: 17, `TestSandSimulation`: 28, `TestSandM1Engine`: 50, `TestSandCollectors`: 41, `TestVehicleBlocker`: 15).
- **Benchmark comparativo M0 vs M1 (`tools/benchmark_sand.gd`, escritorio Windows 11 / AMD Ryzen 7 3700U — NO Android):**
  - Escenario B (gameplay representativo, Cupcake + 2 recolectores):
    - `10k`: `12,41 ms` → **`4,44 ms`** (**+64,2%**) | `25k`: `31,52 ms` → **`8,56 ms`** (**+72,8%**)
    - `50k`: `63,25 ms` → **`12,21 ms`** (**+80,7%**) | `100k`: `122,86 ms` → **`20,76 ms`** (**+83,1%**)
  - Render sync CPU: reducido **99,7%–100%** con `GPU_DUAL_R8` (`0,00–0,03 ms` headless; `0,05–0,08 ms` OpenGL).
- **Evidencia visual y video publicados (`docs/reports/evidence/m1/`):** 6 capturas de escritorio + 3 capturas reales de Android físico + video real de 36 s (`m1_granular_demo.avi`).

---

## 4. Compilación y prueba física Android (M1.7)

| Aspecto | Estado | Detalle |
| :--- | :--- | :--- |
| **SDK Android local** | **Desbloqueado (M1)** | Instalados con autorización `build-tools/36.1.0`, `platforms/android-36` y `cmdline-tools/latest` sin modificar configuraciones globales |
| **APK Debug local** | **Compilada y verificada** | `build/android/cozy-sand-m1-debug.apk` (no versionada en Git), `0.2.0-m1`, `26,44 MB`, SHA256 `97BCA14734FF77395CFF3BC878CD58E1147898D82D1C67E490501A495C816F0A` |
| **Prueba física por ADB** | **Ejecutada y aprobada** | **Xiaomi `24115RA8EG`** (Android 16, Snapdragon 7s Gen 3 / Adreno 810, `OpenGL ES 3.2 - Compatibility`, 100% offline, orientación vertical real `1220×2712`, **60 FPS** en HUD, 0 errores/crashes en `logcat`) |

---

## 5. Próximos pasos

1. **Detener desarrollo y esperar auditoría de ChatGPT sobre M1** (`docs/reports/M1.md` y PR #2).
2. Tras aprobación explícita de M1, iniciar **M2 — Vehicle Puzzle Engine** (no comenzar antes de recibir autorización).
