# Cozy Sand — Estado del Proyecto (`STATUS.md`)

**Última actualización:** 2026-12-28  
**Repositorio oficial:** https://github.com/HikariLucy/Cozy-Sand  
**Rama activa:** `feat/m3-gameplay-refinement` (creada desde `feat/m2-vehicle-puzzle` en `8be3307`)  
**PRs en borrador:** PR #1 (`M0`, aprobado) | PR #2 (`M1`, aprobado) | PR #3 (`M2`, aprobado) | PR #4 (`feat/m3-gameplay-refinement` → `feat/m2-vehicle-puzzle`, listo para auditoría)

---

## 1. Hito actual y progreso

| Campo | Valor |
| :--- | :--- |
| **Hito actual** | **M3 — Gameplay Refinement & Journey Foundations** |
| **Estado del hito** | **Completado — Listo para auditoría (detenido antes de M4)** |
| **Porcentaje estimado de avance (M3)** | **100%** (M3.1–M3.6 completos, verificados y sincronizados en GitHub) |
| **Motor verificado** | Godot `4.8.stable.official.6b1d9928d` (`gl_compatibility`) |

---

## 2. Funcionalidades implementadas

### M0–M2 (aprobados como base)
- Motor granular M1 (`16×16` dirty chunks, GPU Dual-R8), vertical slice *Cozy Sand Summer*, Camila (3 ilustraciones), 5 niveles verificados y validación física en Xiaomi `24115RA8EG`.

### M3 — Gameplay Refinement & Journey Foundations (100% completado)
- **M3.1 — Sistema de tránsito sin colisiones y estación *drive-through* (`puzzle_session.gd`, `vehicle_blocker.gd`, `vehicle_spec.gd`, `traffic_auditor.gd`, `tools/audit_traffic_collisions.gd`):**
  - Geometría dimensionada estrictamente para `LONG_BUS` (`L=3,72`, `W=1,20`): `DEPART_ROAD_Z = -11,20`, `STATION_Z = -8,00`, `ROAD_Z = -4,60`, `STATION_SLOT_XS = [-5,2, -2,6, 0,0, 2,6, 5,2]` y anillo perimetral unidireccional desplazado `2,15` fuera del estacionamiento.
  - Cuatro estados explícitos de bahía (`AVAILABLE`, `RESERVED`, `OCCUPIED`, `RELEASING`): una bahía **nunca** se reasigna hasta que el vehículo saliente abandona físicamente su huella OBB.
  - Curvas redondeadas de 4 segmentos, aceleración/frenado suaves, reserva de caja de incorporación (*merge-box*), prioridad descendente por distancia restante, protección de giro (*tail-swing keepout*) y verificación OBB barrida en cada micro-paso.
  - **Auditoría continua (`tools/audit_traffic_collisions.gd`):** **`12.544` ticks auditados en los 10 niveles, `0` colisiones físicas, hasta `8` vehículos circulando simultáneamente y `10/10` niveles ganados a `0` granos.**
- **M3.2 — Fuente única de verdad cromática (`scripts/core/color_palette.gd`, `tools/color_calibration_scene.tscn`):**
  - `SandColorPalette` centraliza para los 6 identificadores lógicos (compatibles 100% con M0–M2) el color de arena 2D, albedo de carrocería 3D, albedo de techo compensado contra sol cenital, color de carga 3D, chorros 2D, acento UI y nombre legible.
  - Materiales 3D compartidos en caché por `(color_id, rol)` y luz diurna neutra calibrada (`#FFF9F0`).
  - Comparativa visual Antes (M2) vs Después (M3.2): `docs/reports/evidence/m3/01_color_calibration_before_after.png`.
- **M3.3 — Pulido visual de partida, animaciones suaves, batching 3D y UX (`game_level.gd`, `stylized_vehicle_3d.gd`):**
  - Cuadro de arena ampliado (`376×376`) con marco de madera esculpido, barra superior con iconos universales (`⌂`, `↻`, `⚙`), 5 indicadores cromáticos de estación, bahías *drive-through* limpias con chips únicamente en bahías ocupadas, sombras de contacto, vegetación tropical fuera del anillo vial y dirección interpolada suave (`lerp_angle`) con balanceo y cabeceo de suspensión.
  - Consolidación de geometría estática de vehículos en `ArrayMesh` multi-superficie en caché por `(clase, color)` (`~930` nodos `MeshInstance3D` en Nivel 5 reducidos a `~90`, `-90%`).
- **M3.4 — Fundaciones de campaña Arcade 100 niveles y niveles 1–10 jugables (`destination_catalog.gd`, `sand_artwork_generator.gd`, `level_catalog.gd`):**
  - Catálogo modular de 10 destinos temáticos (`1–100`): solo Destino 1 (*Playa de las Cerezas*, `1–10`) disponible; Destinos 2–10 (`11–100`) marcados honestamente como *Próximamente*.
  - Cinco nuevos niveles originales (6: *Palmera al Sol*, 7: *Estrella de Mar*, 8: *Velero Tropical*, 9: *Piña Colada*, 10: *Atardecer de Despedida*), todos verificados en victoria (`0` granos), trampa de derrota y **`0` colisiones en `12.544` ticks**.
- **M3.5 — Diario de Camila, recompensas idempotentes, `SaveManager` v2 y preparación de *Garage Challenge* (`save_manager.gd`, `main_menu.gd`, `game_level.gd`, `docs/GARAGE-CHALLENGE.md`):**
  - Dos primeras postales originales consistentes con Camila: **Postal Nivel 5 (*Nuestro primer atardecer*)** y **Postal Nivel 10 (*Hasta pronto, playa*)**, galería de recuerdos sin spoilers, distintivo de capítulo y estadísticas de victorias/derrotas.
  - Migración segura M2 (`v1`) → M3 (`v2`) sin pérdida de progreso, respaldo `.bak`, recuperación ante JSON corrupto, recompensas estrictamente idempotentes y clave aislada `garage_challenge`.
  - Botón `Dev` retirado de la portada normal y movido a *Opciones de desarrollo* dentro de Ajustes.
- **M3.6 — Pruebas ampliadas, benchmarks comparativos, evidencias reales y APK `0.4.0-m3`:**
  - **Suite headless (`tests/run_tests.gd`):** **362/362 aserciones aprobadas (`0` fallos)** (`151` M0/M1 + `116` M2 + `95` M3).
  - **Benchmarks activos M2 vs M3 (Windows 11 / Ryzen 7 3700U / Vega 10 — NO Android):** Nivel 1 pasó de `32,28 ms` (`31,0 FPS`) a **`20,63 ms` (`48,5 FPS`, `+56,5%`)**; Nivel 5 (30 veh.) pasó de `32,29 ms` (`31,0 FPS`) a **`20,69 ms` (`48,3 FPS`, `+55,8%`)** con coste de tráfico continuo de solo **`0,268–0,722 ms/frame`** y GPU render **`2,04 ms/frame`**.
  - **Evidencias reales (`docs/reports/evidence/m3/`):** 15 capturas PNG + 1 video completo de partida ganada en Nivel 6 (`m3_playthrough_traffic_win.avi`, `41,3 s`, `744 frames @ 18 FPS`).
  - **APK Android debug local (`build/android/cozy-sand-m3-debug.apk`, no versionada en Git):** `0.4.0-m3` (`versionCode=4`, `31,53 MB`, SHA256 `B923E434E83D3611B3D92B18909E93637804E391DBD1F93FE0AE6A8F55C9A245`).

---

## 3. Bloqueos y pendientes honestos

- **Validación física Android de M3:** **Pendiente** (`adb devices -l` no detectó dispositivo conectado al finalizar M3; lista para probar en el Xiaomi `24115RA8EG` con `adb install -r` conservando el guardado M2 real).
- **Audio musical / ASMR avanzado:** Reservado para **M6** (SFX procedurales activos en M3).
- **Niveles 11–100 y modo *Garage Challenge*:** Planificados para **M4/M7** y **M9** respectivamente (no existen botones falsos ni niveles sin validar).

---

## 4. Próximo paso autorizado tras auditoría

Esperar la auditoría de ChatGPT sobre **PR #4** y `docs/reports/M3.md` antes de iniciar **M4 — Level Intelligence, Editor & Solver**.
