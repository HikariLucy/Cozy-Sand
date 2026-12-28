# Cozy Sand — Estado del Proyecto (`STATUS.md`)

**Última actualización:** 2026-12-28  
**Repositorio oficial:** https://github.com/HikariLucy/Cozy-Sand  
**Rama activa:** `feat/m3-gameplay-refinement` (creada desde `feat/m2-vehicle-puzzle` en `8be3307`)  
**PRs en borrador:** PR #1 (`M0`, aprobado) | PR #2 (`M1`, aprobado) | PR #3 (`M2`, aprobado) | PR #4 (`feat/m3-gameplay-refinement` → `feat/m2-vehicle-puzzle`, en curso)

---

## 1. Hito actual y progreso

| Campo | Valor |
| :--- | :--- |
| **Hito actual** | **M3 — Gameplay Refinement & Journey Foundations** |
| **Estado del hito** | **En desarrollo activo (M3.1–M3.5 completados y sincronizados)** |
| **Porcentaje estimado de avance (M3)** | **80%** (M3.1–M3.5 completos: 10 niveles verificados con `0` colisiones en `12.544` ticks, 2 postales de Camila, galería de recuerdos, recompensas idempotentes, `SaveManager` v2 con migración M2 y `362/362` pruebas; falta M3.6: benchmarks activos, capturas/video, APK `0.4.0-m3` y reporte final `M3.md`) |
| **Motor verificado** | Godot `4.8.stable.official.6b1d9928d` (`gl_compatibility`) |

---

## 2. Funcionalidades implementadas

### M0–M2 (aprobados como base)
- Motor granular M1 (`16×16` dirty chunks, GPU Dual-R8), vertical slice *Cozy Sand Summer*, Camila (3 ilustraciones), 5 niveles verificados y validación física en Xiaomi `24115RA8EG`.

### M3 (en progreso)
- **M3.1 — Sistema de tránsito sin colisiones y estación *drive-through* (`puzzle_session.gd`, `vehicle_blocker.gd`, `vehicle_spec.gd`, `traffic_auditor.gd`, `tools/audit_traffic_collisions.gd`):**
  - Geometría dimensionada estrictamente para `LONG_BUS` (`L=3,72`, `W=1,20`): `DEPART_ROAD_Z = -11,20`, `STATION_Z = -8,00`, `ROAD_Z = -4,60`, `STATION_SLOT_XS = [-5,2, -2,6, 0,0, 2,6, 5,2]` y anillo perimetral unidireccional desplazado `2,15` fuera del estacionamiento.
  - Cuatro estados explícitos de bahía (`AVAILABLE`, `RESERVED`, `OCCUPIED`, `RELEASING`): una bahía **nunca** se reasigna hasta que el vehículo saliente abandona físicamente su huella OBB.
  - Curvas redondeadas de 4 segmentos, aceleración/frenado suaves, reserva de caja de incorporación (*merge-box*), protección de radio de giro (*tail-swing keepout*) y verificación OBB barrida en cada micro-paso.
  - **Auditoría continua (`tools/audit_traffic_collisions.gd`):** **`6.049` ticks auditados, `0` colisiones físicas, hasta `8` vehículos circulando simultáneamente y `5/5` niveles ganados a `0` granos.**
- **M3.2 — Fuente única de verdad cromática (`scripts/core/color_palette.gd`, `tools/color_calibration_scene.tscn`):**
  - `SandColorPalette` centraliza para los 6 identificadores lógicos (compatibles 100% con M0–M2) el color de arena 2D, albedo de carrocería 3D, albedo de techo compensado contra sol cenital, color de carga 3D, chorros 2D, acento UI y nombre legible.
  - Materiales 3D compartidos en caché por `(color_id, rol)` y luz diurna neutra calibrada (`#FFF9F0`), logrando correspondencia inequívoca entre los 6 colores (separación clara Amarillo Limón vs Naranja, Azul Cielo vs Verde Menta, Fresa vs Morado Lavanda).
  - Comparativa visual Antes (M2) vs Después (M3.2) publicada en `docs/reports/evidence/m3/01_color_calibration_before_after.png`.
- **M3.3 — Pulido visual de partida, animaciones suaves y UX (`game_level.gd`, `stylized_vehicle_3d.gd`):**
  - Cuadro de arena ampliado (`376×376`) con marco de madera esculpido más profundo.
  - Barra superior limpia con iconos universales (`⌂`, `↻`, `⚙`) sin abreviaturas y 5 indicadores cromáticos de estado de estación.
  - Bahías *drive-through* limpias con postes divisores de madera y etiquetas flotantes únicamente en bahías ocupadas (`%` / `⏳`).
  - Sombras de contacto bajo cada vehículo, vegetación tropical, rocas y conchas fuera del anillo vial, y dirección interpolada suave (`lerp_angle`) con balanceo lateral y cabeceo de suspensión en aceleración/frenado.
  - Vista previa verificada en `docs/reports/evidence/m3/02_m3_gameplay_polished.png` mostrando un bus largo azul circulando tras un bus largo amarillo con amplia holgura física real.
- **M3.4 — Fundaciones de campaña Arcade 100 niveles y niveles 1–10 jugables (`destination_catalog.gd`, `sand_artwork_generator.gd`, `level_catalog.gd`):**
  - Catálogo modular de 10 destinos temáticos (`1–100`): solo Destino 1 (*Playa de las Cerezas*, `1–10`) disponible; Destinos 2–10 (`11–100`) marcados honestamente como *Próximamente*.
  - Cinco nuevos niveles originales (6: *Palmera al Sol*, 7: *Estrella de Mar*, 8: *Velero Tropical*, 9: *Piña Colada*, 10: *Atardecer de Despedida*), todos verificados en victoria (`0` granos), trampa de derrota y **`0` colisiones en `12.544` ticks**.
- **M3.5 — Diario de Camila, recompensas idempotentes, `SaveManager` v2 y preparación de *Garage Challenge* (`save_manager.gd`, `main_menu.gd`, `game_level.gd`, `docs/GARAGE-CHALLENGE.md`):**
  - Dos primeras postales originales consistentes con Camila: **Postal Nivel 5 (*Nuestro primer atardecer*)** y **Postal Nivel 10 (*Hasta pronto, playa*)**, galería de recuerdos sin spoilers, distintivo de capítulo y estadísticas de victorias/derrotas.
  - Migración segura M2 (`v1`) → M3 (`v2`) sin pérdida de progreso, respaldo `.bak`, recuperación ante JSON corrupto, recompensas estrictamente idempotentes y clave aislada `garage_challenge`.
  - Botón `Dev` retirado de la portada normal y movido a *Opciones de desarrollo* dentro de Ajustes.

---

## 3. Pruebas actuales

- **Suite headless (`tests/run_tests.gd`):** **362/362 aserciones aprobadas (`0` fallos)** (`151` M0/M1 + `116` M2 + `95` M3).
- **Auditor continuo de tráfico (`tools/audit_traffic_collisions.gd`):** **PASS (`12.544` ticks en los 10 niveles, `0` colisiones)**.

---

## 4. Próximos pasos inmediatos

1. **M3.2:** Fuente única de verdad cromática + calibración exacta arena/carrocería/carga/chorros + escena comparativa antes/después.
2. **M3.3:** Pulido visual del cuadro, estación, estacionamiento, decoración tropical, animaciones de giro/aceleración y UX (iconos limpios, `Dev` oculto).
3. **M3.4:** Catálogo modular de 10 destinos (100 niveles planificados) + 5 nuevos niveles originales cerrando *Playa de las Cerezas* (niveles 1–10 verificados).
4. **M3.5:** Diario de Camila (2 postales ya listas), galería de recuerdos, recompensas idempotentes, `SaveManager` v2 con migración segura M2→M3 y documento de diseño *Garage Challenge*.
5. **M3.6:** Suite ampliada M3, benchmarks comparativos M2 vs M3, capturas/videos, `cozy-sand-m3-debug.apk` (`0.4.0-m3`), `docs/reports/M3.md` y prueba física si hay teléfono conectado.
