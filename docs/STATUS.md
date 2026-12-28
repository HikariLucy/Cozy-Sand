# Cozy Sand — Estado del Proyecto (`STATUS.md`)

**Última actualización:** 2026-12-28  
**Repositorio oficial:** https://github.com/HikariLucy/Cozy-Sand  
**Rama activa:** `feat/m1-granular-physics` (creada desde `feat/m0-foundation` en `379d956`)  
**PR en borrador:** PR #1 (`feat/m0-foundation` -> `main`, sin merge automático) | PR M1 (`feat/m1-granular-physics` -> `feat/m0-foundation`)  

---

## 1. Hito actual y progreso

| Campo | Valor |
| :--- | :--- |
| **Hito actual** | **M1 — Granular Physics Engine** |
| **Estado del hito** | **En desarrollo activo (M1.1–M1.6 completados; M1.7 Android en progreso)** |
| **Porcentaje estimado de avance (M1)** | **82%** (M1.1–M1.6 completos y medidos; generando APK debug M1.7 y evidencias visuales/video) |
| **Motor verificado** | Godot `4.8.stable.official.6b1d9928d` (`gl_compatibility`) |

---

## 2. Funcionalidades implementadas

### M0 (aprobado como base)
- Documentación fundacional (`AGENTS.md`, `README.md`, `docs/*`), proyecto Godot 4 `720×1280`, laboratorios experimentales M0.3/M0.4/Combinado, `60/60` pruebas headless, evidencia visual/video y preset Android debug.

### M1 (en progreso)
- **M1.1 — Motor granular optimizado (`scripts/sand/sand_simulation.gd`):**
  - Particionado en *dirty chunks* configurables (`16×16` por defecto) con suspensión automática de bloques inactivos y reactivación de vecinos/cruces entre bloques.
  - Modo de referencia de barrido completo (`use_dirty_chunks = false`) para auditoría de paridad bit a bit.
  - PRNG determinista sin estado basado en `(x, y, tick, seed)` que garantiza resultados idénticos independientemente del orden de suspensión de chunks.
  - Eliminación de copias Copy-on-Write (`PackedByteArray`) durante `step()`.
  - Contador monotónico `state_revision` para desacoplar renderizado sin mutar la simulación.
  - Conteo exacto incremental por color (`color_counts`, `extracted_by_color`) y estado `hold_until_extraction`.
- **M1.2 — Renderizado GPU Shader (`scripts/sand/sand_render.gdshader`, `scripts/sand/sand_renderer.gd`):**
  - Shader `CanvasItem` compatible con `gl_compatibility` / Android OpenGL ES 3.0 con filtrado `nearest` y paleta `256×1` RGBA8.
  - Modo principal `GPU_DUAL_R8` (subida directa de `cells` R8 y `shades` R8 sin bucle por píxel en CPU), modo `GPU_RG8` (para comparativa objetiva) y alternativa diagnóstica `CPU_RGBA8`.
  - Contrato de solo lectura sobre `SandSimulation` basado en `state_revision` (cero mutación de la simulación y salto automático de subida si no hubo cambios).
- **M1.3 — Física visual gradual y 3 ilustraciones originales (`scripts/sand/sand_artwork_generator.gd`):**
  - Tres ilustraciones 100% construidas con partículas simuladas individuales: **Cupcake Pastel**, **Flor con Hojas** y **Gatito Dormido**.
  - Superficie de extracción inferior amplia sin esquinas muertas (drenaje completo 100% verificado sin teletransporte) e ilustración intacta antes de iniciar la extracción (`hold_until_extraction`).
  - Control independiente de velocidad de simulación, cadencia de gravedad (`gravity_rate`) y caudal por recolector.
- **M1.4 — Extracción selectiva por color (`scripts/sand/sand_collector.gd`, `scripts/sand/sand_simulation.gd`):**
  - Contrato desacoplado `SandCollector` preparado para múltiples recolectores simultáneos (base para la estación de 5 vehículos en M3).
  - Extracción estricta únicamente del color solicitado y únicamente de granos físicamente accesibles en `region_y` (cero túneles a través de capas, cero superación de capacidad, consumo lógico único y estado `WAITING_FOR_COLOR` cuando el color es inaccesible).
- **M1.5 — Laboratorio visual de recolección (`scripts/sand/granular_playground.gd`, `scripts/ui/perf_overlay.gd`):**
  - Selector de las 3 ilustraciones originales y resoluciones (`128×128`, `192×192`, `256×256`).
  - 5 recolectores de prueba con colores, capacidades, activación/desactivación individual, barras de llenado, estados en vivo y flujo visual decorativo de granos hacia cada recolector.
  - Presets `Lenta` / `Normal` / `Rápida`, controles independientes de velocidad, gravedad y caudal, selector `M1 GPU` vs `M0 CPU`, y panel de diagnóstico ocultable.

---

## 3. Pruebas y benchmarks

- **Suite automatizada headless (`tests/run_tests.gd`):** **151/151 aserciones aprobadas (`0` fallos)** en Godot `4.8-stable` (`TestProjectBoot`: 17, `TestSandSimulation`: 28, `TestSandM1Engine`: 50, `TestSandCollectors`: 41, `TestVehicleBlocker`: 15).
- **Benchmark comparativo M0 vs M1 (`tools/benchmark_sand.gd`, escritorio Windows 11 / AMD Ryzen 7 3700U — NO Android):**
  - Escenario B (gameplay representativo, Cupcake + 2 recolectores selectivos):
    - `10k` (`112×112`): `12,41 ms` (M0) → **`4,44 ms`** (M1, **+64,2%**; Render `5,84 ms` → `0,01 ms`).
    - `25k` (`174×174`): `31,52 ms` (M0) → **`8,56 ms`** (M1, **+72,8%**; Render `14,77 ms` → `0,02 ms`).
    - `50k` (`244×244`): `63,25 ms` (M0) → **`12,21 ms`** (M1, **+80,7%**; Render `29,47 ms` → `0,02 ms`).
    - `100k` (`344×344`): `122,86 ms` (M0) → **`20,76 ms`** (M1, **+83,1%**; Render `57,23 ms` → `0,03 ms`).
  - Benchmark de fotograma real GPU (`tools/benchmark_gui_fps.tscn`, Radeon RX Vega 10):
    - `128×128` (`14.074` granos): M0 `20,7 FPS` (`48,33 ms`) → M1 **`31,8 FPS`** (`31,47 ms`, Sim `5,17 ms`, Render GPU `0,06 ms`).
    - `192×192` (`32.244` granos): M0 `9,1 FPS` (`110,20 ms`) → M1 **`22,4 FPS`** (`44,65 ms`, Sim `7,89 ms`, Render GPU `0,05 ms`).

---

## 4. Compilación Android y bloqueos actuales

| Aspecto | Estado | Detalle |
| :--- | :--- | :--- |
| **Preset `export_presets.cfg`** | Listo | `Android Debug`, `com.hikarilucy.cozysand`, `arm64-v8a`, `permissions/internet=false`, sin secretos ni credenciales |
| **JDK 17 / `ANDROID_HOME` / `debug.keystore` / Plantillas `4.8.stable`** | Verificados | Detectados correctamente por Godot `4.8-stable` |
| **Bloqueo puntual de compilación APK debug** | **Bloqueado (SDK local)** | Godot `4.8-stable` requiere `build-tools/36.1.0`; el equipo tiene instalados `34.0.0` y `36.0.0`. Ver pasos exactos en `docs/ANDROID-BUILD.md` |
| **Perfilado en Android físico** | Pendiente (M1) | No se han hecho afirmaciones de rendimiento en Android; solo mediciones de escritorio |

---

## 5. Próximos pasos

1. **Esperar auditoría formal de M0** (revisión de código, documentación, pruebas, capturas y PR #1).
2. Tras aprobación explícita de M0, iniciar **M1 — Granular Physics Engine**:
   - Migrar el coloreado de `SandRenderer` a shader `CanvasItem` en GPU (`FORMAT_RG8`).
   - Implementar *dirty chunks* (`16×16`) para evitar barrido de granos en reposo.
   - Instalar `build-tools/36.1.0` (con autorización) para generar APK debug local y perfilar en dispositivo Android real.
