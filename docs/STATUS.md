# Cozy Sand — Estado del Proyecto (`STATUS.md`)

**Última actualización:** 2026-12-28  
**Repositorio oficial:** https://github.com/HikariLucy/Cozy-Sand  
**Rama activa:** `feat/m2-vehicle-puzzle` (creada desde `feat/m1-granular-physics` en `a0c17c8`)  
**PRs en borrador:** PR #1 (`feat/m0-foundation` → `main`, aprobado sin merge) | PR #2 (`feat/m1-granular-physics` → `feat/m0-foundation`, aprobado sin merge) | PR #3 (`feat/m2-vehicle-puzzle` → `feat/m1-granular-physics`, **listo para auditoría**)

---

## 1. Hito actual y progreso

| Campo | Valor |
| :--- | :--- |
| **Hito actual** | **M2 — Vehicle Puzzle Engine & Playable Vertical Slice ("Cozy Sand Summer")** |
| **Estado del hito** | **Completado (100%) — En espera de auditoría de ChatGPT (no iniciar M3 automáticamente)** |
| **Porcentaje estimado de avance (M2)** | **100%** (motor 8-dir + SAT swept-OBB, 3 clases de vehículos 3D con carga de arena, estación 5 espacios, 5 niveles verificados, Camila 3 ilustraciones, escena jugable vertical, menú principal tropical, `247/247` pruebas, benchmarks activos, 15 capturas + 2 videos y APK debug `0.3.0-m2` lista) |
| **Motor verificado** | Godot `4.8.stable.official.6b1d9928d` (`gl_compatibility`) |

---

## 2. Funcionalidades implementadas

### M0 & M1 (aprobados como base)
- Documentación fundacional, motor granular 2D determinista con dirty chunks `16×16`, shader GPU `Dual-R8`, extracción selectiva por color sin túneles, `151/151` pruebas headless y prueba física M1 en Xiaomi `24115RA8EG`.

### M2 (completado — en auditoría)
- **Identidad visual "Cozy Sand Summer" (`scripts/core/app_config.gd`):** paleta tropical vibrante, botones 3D con bisel/sombra suave y adaptación a *safe areas*.
- **Camila — 3 ilustraciones originales (`assets/textures/camila/`):** `camila_beach_hero.jpg`, `camila_victory.jpg` y `camila_defeat.jpg` (sin acceso local a recursos de Dantopia, documentado honestamente).
- **Vehículos 3D estilizados (`scripts/vehicles/stylized_vehicle_3d.gd`, `scripts/vehicles/vehicle_spec.gd`):** Auto pequeño, Minibús y Bus largo con parachoques, ventanas, espejos, faros, ruedas con tapacubos, flecha superior, **8 orientaciones** y **montículo 3D de arena creciente** durante la recolección.
- **Motor de estacionamiento y sesión (`scripts/vehicles/vehicle_blocker.gd`, `scripts/gameplay/puzzle_session.gd`):** colisión barrida 2D SAT sobre OBB completos, reserva atómica de 5 espacios, rutas perimetrales sin teletransporte, extracción selectiva únicamente al llegar a estación, victoria exacta (`0` granos) y derrota real por bloqueo sin falsos positivos.
- **5 niveles originales verificados (`scripts/sand/sand_artwork_generator.gd`, `scripts/levels/level_catalog.gd`, `tools/verify_levels.gd`):** *Fresa de Verano* (10), *Helado Arcoíris* (14), *Gatito Playero* (18), *Castillo de Arena* (24) y *Cerezas de Camila* (30) — todos `5/5 PASS` en victoria (`0` granos) y trampa de derrota.
- **Escena jugable vertical (`scenes/gameplay/game_level.tscn`) + Menú Principal tropical (`scenes/main/main.tscn`):** ambientación de playa 3D, chorros de arena cayendo al vehículo, overlays de Victoria/Derrota con Camila, recuerdo de la ilustración, Ajustes, SFX procedurales (`SoundFX`), guardado offline (`SaveManager`) y modal `Dev` discreto para laboratorios M0/M1.

---

## 3. Pruebas, benchmarks y evidencias

- **Suite automatizada headless (`tests/run_tests.gd`):** **247/247 aserciones aprobadas (`0` fallos)** (`151` regresión M0/M1 + `96` nuevas M2).
- **Benchmark de partida activa (`tools/benchmark_m2_gameplay.tscn`, Windows 11 / Ryzen 7 3700U / Radeon RX Vega 10 OpenGL 3.3 Compatibility — NO Android):**
  - Nivel 1 (10 vehículos): `avg=32,28 ms` (`31,0 FPS`), `sim=5,60 ms`, `gpu_sync=0,08 ms`, `66,5 MB`.
  - Nivel 3 (18 vehículos): `avg=28,88 ms` (`34,6 FPS`), `sim=4,71 ms`, `gpu_sync=0,06 ms`, `69,0 MB`.
  - Nivel 5 (30 vehículos): `avg=32,29 ms` (`31,0 FPS`), `sim=4,29 ms`, `gpu_sync=0,07 ms`, `72,9 MB`.
  - Tiempos de renderizado sin cuantización VSync (Movie Maker): `CPU 2,20 ms/frame`, `GPU 3,29 ms/frame` (partida ganada).
- **Evidencia real publicada (`docs/reports/evidence/m2/`):** **15 capturas 9:16 de escritorio** (`405×720`) + **3 capturas reales en Android físico** (`1220×2712` en Xiaomi `24115RA8EG`) + **2 videos reales** (`m2_playthrough_win.avi`, `17,0 s` y `m2_playthrough_defeat.avi`, `10,1 s`).

---

## 4. Estado Android (M2)

| Aspecto | Estado | Detalle |
| :--- | :--- | :--- |
| **APK Debug local** | **Compilada y firmada** | `build/android/cozy-sand-m2-debug.apk` (no versionada en Git), `0.3.0-m2` (`versionCode=3`), `29,38 MB`, SHA256 `4BFFC212BE5C210B33EFAE065928D7216A0875323F38A514557DFF31A8CF4AD3`, `com.hikarilucy.cozysand`, `arm64-v8a`, `permissions/internet=false`, orientación vertical |
| **Prueba física por ADB** | **Ejecutada y aprobada** | **Xiaomi `24115RA8EG`** (Android 16, `1220×2712`, Adreno 810, `OpenGL ES 3.2 - Compatibility`, `GPU P50/P95: 2 ms / 3 ms`, `0` errores en `logcat`, Nivel 1 jugado y completado a `7861/7861` granos + Nivel 2 activo verificado offline). |

---

## 5. Próximos pasos

1. **Detener desarrollo y esperar auditoría de ChatGPT sobre M2** (`docs/reports/M2.md` y PR #3).
2. No avanzar a M3 sin aprobación explícita.
