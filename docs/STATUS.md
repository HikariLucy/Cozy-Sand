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
| **Estado del hito** | **En desarrollo activo (M3.1 completado y sincronizado)** |
| **Porcentaje estimado de avance (M3)** | **20%** (M3.1 tránsito sin colisiones + estación *drive-through* + 4 estados de bahía + auditor continuo verificados con `0` colisiones en `6.049` ticks y `247/247` pruebas; siguen M3.2 color, M3.3 pulido visual/animación, M3.4 10 niveles, M3.5 diario de Camila/recompensas/Save v2 y M3.6 tests/benchmarks/APK) |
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

---

## 3. Pruebas actuales

- **Suite headless (`tests/run_tests.gd`):** **247/247 aserciones aprobadas (`0` fallos)**.
- **Auditor continuo de tráfico (`tools/audit_traffic_collisions.gd`):** **PASS (`6.049` ticks, `0` colisiones)**.

---

## 4. Próximos pasos inmediatos

1. **M3.2:** Fuente única de verdad cromática + calibración exacta arena/carrocería/carga/chorros + escena comparativa antes/después.
2. **M3.3:** Pulido visual del cuadro, estación, estacionamiento, decoración tropical, animaciones de giro/aceleración y UX (iconos limpios, `Dev` oculto).
3. **M3.4:** Catálogo modular de 10 destinos (100 niveles planificados) + 5 nuevos niveles originales cerrando *Playa de las Cerezas* (niveles 1–10 verificados).
4. **M3.5:** Diario de Camila (2 postales ya listas), galería de recuerdos, recompensas idempotentes, `SaveManager` v2 con migración segura M2→M3 y documento de diseño *Garage Challenge*.
5. **M3.6:** Suite ampliada M3, benchmarks comparativos M2 vs M3, capturas/videos, `cozy-sand-m3-debug.apk` (`0.4.0-m3`), `docs/reports/M3.md` y prueba física si hay teléfono conectado.
