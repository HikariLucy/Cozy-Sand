# Informe Técnico — M3 Hotfix (`0.4.1-m3`): Corrección Crítica de Tránsito y Auditoría de 1.120 Simulaciones

**Proyecto:** Cozy Sand  
**Repositorio:** https://github.com/HikariLucy/Cozy-Sand  
**Rama / PR integrados en `main`:** `feat/m3-gameplay-refinement` ([PR #4](https://github.com/HikariLucy/Cozy-Sand/pull/4))  
**Versión Android corregida:** `0.4.1-m3` (`versionCode = 5`)  
**Fecha:** 2026-12-28  

---

## 1. Incidente Reportado en Android Real

Durante pruebas manuales reales en un **Xiaomi Android 16**, en el **Nivel 3 — Gatito Playero**, un bus azul quedó bloqueado indefinidamente al girar en la esquina inferior derecha de la carretera perimetral junto a un vehículo naranja. Era posible liberar otros vehículos, pero ninguno de los dos bloqueados lograba recuperar la circulación normal.

---

## 2. Reproducción Empírica Previa a la Corrección

Antes de modificar una sola línea del motor de tráfico, se creó un reproductor determinista sobre el Nivel 3 real (`200` semillas con pulsaciones rápidas). El fallo se reprodujo de inmediato con trazas forenses completas:

- **Semilla `12` (`tick=163`, escena equivalente a la reportada en Xiaomi):**
  - `l3_sky_mini3` (Minibús azul, `pos=(4.99, 11.45)`, girando hacia el Oeste en la esquina inferior derecha, `slot=2`, `prio=141.3`) quedó atrapado por `OBB(l3_sky_car1, d=2.12)`.
  - `l3_sky_car1` (Auto azul, `pos=(7.09, 11.76)`, detrás de `l3_sky_mini3`, `slot=1`, `prio=140.7`) tenía **menor número de prioridad** (`140.7 < 141.3`) solo porque su bahía asignada (`slot 1`) estaba más cerca que `slot 2`, por lo que ignoró el *keepout* de giro, se pegó al parachoques trasero de `l3_sky_mini3` y bloqueó su rotación de cola.
  - Detrás, `l3_pch_mini2` (Minibús naranja, `pos=(8.85, 9.50)`) quedó retenido indefinidamente en la misma esquina inferior derecha.
- **Semillas `3`, `11`, `22` y `37` (causas adicionales descubiertas en la reproducción):**
  - Salidas Norte hacia `ROAD_Z` girando prematuramente (`first_corner_radius = 1,25`) con separación insuficiente (`ROAD_Z - STATION_Z = 3,40 < 4,054`) frente a un `LONG_BUS` estacionado en bahía.
  - Discrepancia de signo en márgenes de despacho (`check_path` restando `-0,08` vs `swept_step_collides` sumando `+0,005`).
  - Espera simétrica entre vehículos recién liberados en cruces ortogonales internos (`EXITING_LOT`) y entre dos bahías saliendo simultáneamente sobre `DEPART_ROAD_Z`.

---

## 3. Correcciones Estructurales Implementadas (Sin Teletransporte ni Ghosting)

1. **Prioridad monótona 1D independiente de la bahía (`_ring_arc_progress` en `scripts/gameplay/puzzle_session.gd`):**
   - El orden de prioridad en el anillo perimetral horario usa el progreso real sobre la carretera perimetral, totalmente desacoplado de la bahía destino (`0..4`).
   - El *keepout* frontal utiliza geometría direccional asimétrica con desempate determinista por `tap_order`, haciendo matemáticamente imposible un ciclo mutuo de espera.
2. **Geometría ampliada para envolvente completa de giro de `LONG_BUS`:**
   - `ROAD_Z = -5,15` (`2,35` u. libres al Norte de `lot_bounds`), `STATION_Z = -9,35` (`4,20` u. detrás de `ROAD_Z` > `4,054` de dos `LONG_BUS` en diagonal máxima + margen de seguridad) y `DEPART_ROAD_Z = -12,65` (`3,30` u. libres delante de bahía).
   - Radio de primer giro al salir del lote compactado a `0,45` (`TURN_RADIUS = 1,25` en esquinas exteriores y bahías), garantizando que incluso un `LONG_BUS` salga completamente del estacionamiento antes de rotar.
3. **Reserva de esquinas y caja de incorporación (`_is_merge_box_blocked`):**
   - Ningún vehículo entra desde el lote a una esquina perimetral ocupada o congestionada sin espacio de continuación.
   - En `DEPART_ROAD_Z`, exclusión mutua estricta: un vehículo en bahía espera en `bay_hold_z = DEPART_ROAD_Z + 1,35 + L/2` ante cualquier vehículo ya comprometido en el bulevar, y entre bahías simultáneas siempre sale primero la más al Este.
4. **Alineación estricta de holguras de colisión (`scripts/vehicles/vehicle_blocker.gd`):**
   - Inclusión estricta: despacho (`+0,015`) > movimiento frente a estacionados (`+0,005`) > auditor físico (`0,000`), eliminando por construcción roces y bloqueos tras despacho.
5. **Separación explícita entre bloqueo técnico y derrota legítima:**
   - **Derrota legítima (`SessionState.DEFEAT`):** únicamente cuando los 5 espacios están ocupados/reservados, no hay vehículos en tránsito ni bahías en `RELEASING`, y no queda arena cayendo ni extracción activa.
   - **Bloqueo técnico (`has_technical_traffic_stall()` / `get_traffic_diagnostics()`):** supervisa progreso de cada vehículo móvil (`stall_ticks`, `wait_ticks`, `max_vehicle_wait_ticks`, `get_orphaned_reservation_count()`), emite evento diagnóstico `"technical_traffic_stall"` y **nunca** se presenta como derrota del jugador.

---

## 4. Auditoría Intensiva de Tránsito (`tools/stress_test_traffic.gd`)

Se ejecutaron **`1.120` simulaciones reales** (`317.021` ticks auditados cuadro a cuadro con `TrafficAuditor` SAT exacto) cubriendo:
- **Parte A:** `20` partidas completas en resolución completa `96×96` (`2` por nivel en niveles 1–10: pulsaciones rápidas + victorias completas + pausa/reanudación/pérdida de foco + reinicio).
- **Parte B:** `1.000` partidas multi-semilla de alta rotación (`100` semillas reproducibles × los `10` niveles: ráfagas 1–2 ticks, cadencia mixta y victorias guiadas).
- **Parte C:** `100` pruebas extremas sintéticas de congestión en las **4 esquinas** con **8 `LONG_BUS` consecutivos** + vehículos mixtos + pausa/foco/reinicio en mitad de giro.

| Métrica auditada | Resultado real verificado |
| :--- | :---: |
| **Simulaciones reales ejecutadas** | **`1.120`** (`343,4 s` en escritorio Windows 11 / Ryzen 7 3700U) |
| **Ticks totales auditados (SAT exacto)** | **`317.021`** |
| **Máximo de vehículos circulando simultáneamente** | **`8`** |
| **Colisiones físicas** | **`0`** |
| **Bloqueos técnicos de tránsito** | **`0`** |
| **Victorias legítimas** | **`59`** |
| **Derrotas legítimas** | **`487`** |
| **Partidas detenidas por tope de ticks (sin fallo)** | **`574`** |
| **Tiempo máximo de espera de un vehículo** | **`133` ticks (`4,43 s` @ 30 Hz)** |
| **Reservas huérfanas** | **`0`** |
| **Errores de simulación / conservación** | **`0`** |
| **Veredicto global (`tools/stress_test_traffic.gd`)** | **`PASS` (`STRESS_EXIT=0`)** |

### Regresión adicional verificada
- **Suite completa (`tests/run_tests.gd`):** **`378/378` aserciones aprobadas (`0` fallos)** (`+16` aserciones nuevas reproduciendo las semillas del Nivel 3, salida Norte tras `LONG_BUS`, pausa/foco y separación bloqueo técnico vs derrota legítima).
- **Auditor continuo de campaña (`tools/audit_traffic_collisions.gd`):** **`10/10` niveles ganados (`13.052` ticks, `0` colisiones)**.
