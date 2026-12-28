# Cozy Sand — Estado del Proyecto (`STATUS.md`)

**Última actualización:** 2026-12-28  
**Repositorio oficial:** https://github.com/HikariLucy/Cozy-Sand  
**Rama activa:** `feat/m0-foundation`  
**PR en borrador:** https://github.com/HikariLucy/Cozy-Sand/pull/1  

---

## 1. Hito actual y progreso

| Campo | Valor |
| :--- | :--- |
| **Hito actual** | **M0 — Foundation & Technical Playground** |
| **Estado del hito** | **Completado — En espera de auditoría (no iniciar M1 todavía)** |
| **Porcentaje estimado de avance (M0)** | **100%** (subhitos M0.1–M0.7 implementados y documentados; bloqueo puntual de SDK Android documentado con pasos exactos) |
| **Motor verificado** | Godot `4.8.stable.official.6b1d9928d` (`gl_compatibility`) |

---

## 2. Funcionalidades implementadas (M0)

- **Documentación fundacional (M0.1):** `README.md`, `AGENTS.md` (con política de sincronización continua), `LICENSE` (MIT), `.gitignore`, `.gitattributes`, `docs/GAME-DESIGN.md`, `docs/ARCHITECTURE.md`, `docs/ROADMAP.md`, `docs/ART-DIRECTION.md`, `docs/PHYSICS-DESIGN.md`, `docs/LEVEL-DESIGN.md`, `docs/ANDROID-BUILD.md`, `docs/TESTING.md`, `docs/STATUS.md` y `docs/reports/M0.md`.
- **Proyecto Godot 4 vertical (M0.2):** `720 × 1280` lógico (`canvas_items` + `expand`), orientación `portrait`, emulación táctil, helper de *safe areas* y estructura modular preparada para M1–M9.
- **Granular Physics Playground (M0.3 — Experimental):** autómata celular 2D sobre `PackedByteArray`, ilustración original pastel precargada, abertura inferior con flujo progresivo controlable, pausa/reinicio/velocidad/caudal, renderizado desacoplado `ImageTexture` y panel de diagnóstico en vivo.
- **Vehicle 3D Technical Playground (M0.4 — Experimental):** auto pequeño, minibús y bus largo 3D originales con cámara ortográfica, flechas direccionales, iluminación cálida con sombras suaves, detección geométrica pura de bloqueos (`VehicleBlocker`) y movimiento rectilíneo únicamente con trayectoria libre.
- **Vista Combinada 2D + 3D (Experimental):** composición vertical en una pantalla (arena 2D arriba + maqueta de 5 espacios en medio + vehículos 3D abajo).
- **Evidencia visual real publicada:** 6 capturas PNG (`docs/reports/evidence/01..06_*.png`) y video corto (`docs/reports/evidence/m0_lab_demo.avi`).

---

## 3. Pruebas y benchmarks

- **Suite automatizada headless (`tests/run_tests.gd`):** **60/60 aserciones aprobadas (`0` fallos)** en Godot `4.8-stable` (`TestProjectBoot`: 17, `TestSandSimulation`: 28, `TestVehicleBlocker`: 15).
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
