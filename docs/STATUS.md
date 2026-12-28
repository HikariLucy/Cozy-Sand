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
| **Estado del hito** | **En desarrollo activo (M1.1–M1.5 completados)** |
| **Porcentaje estimado de avance (M1)** | **68%** (M1.1–M1.4 + M1.5 laboratorio visual de recolección completados) |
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
- **Benchmark granular headless (`tools/benchmark_sand.gd`, escritorio Windows 11 / AMD Ryzen 7 3700U — NO Android):**
  - `10.000` partículas (`128×140`): `6,13 ms` tick prom. | `6,64 ms` render sync CPU.
  - `25.000` partículas (`200×210`): `12,05 ms` tick prom. | `12,52 ms` render sync CPU.
  - `50.000` partículas (`280×290`): `25,98 ms` tick prom. | `29,22 ms` render sync CPU.
  - `100.000` partículas (`380×400`): `51,83 ms` tick prom. | `57,64 ms` render sync CPU.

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
