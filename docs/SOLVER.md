# Cozy Sand — Documentación Técnica del Solucionador (`PuzzleSolver`)

**Hito:** M4 — Level Intelligence, Editor & Solver  
**Archivo fuente:** [`scripts/solver/puzzle_solver.gd`](../scripts/solver/puzzle_solver.gd)  
**Motor:** Godot `4.8-stable` (GDScript con tipado estático, 100% determinista y offline)

---

## 1. Propósito y fidelidad a reglas reales

`PuzzleSolver` resuelve niveles de **Cozy Sand** ejecutando las **reglas reales del juego**, sin atajos ni simplificaciones que ignoren la física granular:

- **Bloqueos físicos exactos:** Evalúa salidas mediante `VehicleBlocker.can_exit()` (SAT 2D sobre OBBs barridos con dimensiones reales de `SMALL_CAR`, `MINIBUS`, `LONG_BUS` y las 8 orientaciones).
- **Estación de 5 bahías reales:** Respeta el límite estricto de 5 espacios, las capacidades individuales exactas de cada vehículo y la liberación automática de bahía únicamente al completarse la capacidad.
- **Simulación granular real:** Utiliza `SandSimulation` real (`SandSimulation.clone_state()` + `SandCollector` + `sim.step()`) con gravedad, deslizamientos diagonales, extracción selectiva estrictamente en la fila inferior accesible (`height - 3`) y **cero tunelización** a través de otros colores.
- **Acciones de espera legales:** Al verificar secuencias contra el motor completo (`PuzzleSession`), incorpora acciones de espera legales mientras el tráfico circula, las bahías pasan de `RELEASING` a `AVAILABLE` y la arena cae por gravedad.

---

## 2. Algoritmo de búsqueda

`PuzzleSolver.solve_level()` emplea **Búsqueda Best-First / A\* con Evaluación Perezosa (Lazy Evaluation)** y **deduplicación canónica de estados**:

1. **Pre-validación matemática instantánea:**
   - Si algún color presente en la ilustración tiene menos capacidad total vehicular que granos reales (`grains[c] > sum(cap[c])`), devuelve inmediatamente `UNSOLVABLE`.
2. **Evaluación perezosa de aristas (`_enqueue_lazy_children`):**
   - Al expandir un estado, calcula en O(N) la accesibilidad de colores en la fila inferior (`sim.get_bottom_accessible_colors()`) y la distancia transitiva en el grafo de bloqueos (`_compute_blocker_hops`: `hop 0` = color accesible; `hop 1` = desbloquea directamente un vehículo de color accesible; `hop k` = cadena de profundidad `k`).
   - Encola transiciones ligeras `(parent_state, v_idx)` en un min-heap binario determinista (desempate estricto por `seq_id`).
   - **Solo cuando una transición es extraída del heap** se clona `SandSimulation` y se ejecuta `_drain_until_quiescent()`.
3. **Optimización exacta de drenaje cero:**
   - Si la arena está en reposo (`active_particles == 0`, `active_chunks == 0`) y el color del vehículo recién enviado tiene `0` granos accesibles en la fila inferior, no puede extraerse ni moverse ningún grano: el estado hijo comparte la referencia inmutable de `SandSimulation` con costo `0` de clonación y `0` ticks físicos.
4. **Poda exacta de deadlocks y deduplicación canónica:**
   - Si tras estabilizarse la arena las 5 bahías siguen ocupadas y quedan granos (`station.size() >= 5 and total_particles > 0`), la rama es una derrota legítima garantizada y se descarta sin explorar hijos.
   - `_canonical_state_key()` calcula una firma independiente del orden de bahías combinando los índices estacionados ordenados, el multiconjunto ordenado de `(color, remaining_capacity)` en estación, `total_particles` y `sim.get_state_hash()` (FNV-1a), colapsando permutaciones equivalentes.

---

## 3. Estados explícitos de salida

| Estado (`SolverStatus`) | Significado riguroso |
|---|---|
| `SOLVED` | Solución encontrada **y verificada independientemente** contra un `PuzzleSession` real nuevo + `TrafficAuditor` (`VICTORY`, `0` granos restantes, `0` colisiones físicas, `0` bloqueos técnicos). |
| `UNSOLVABLE` | Devuelto **únicamente** cuando existe una demostración matemática independiente del tiempo y de la concurrencia: falta de vehículos/arena, capacidad total inferior a los granos del color, o certificado geométrico de punto fijo (`_check_geometric_reachability_impossibility`) donde un ciclo de bloqueos hace inalcanzable la capacidad necesaria de algún color. |
| `UNKNOWN` | Límite de presupuesto alcanzado (`max_nodes` o `max_time_ms` medido estrictamente sobre `search_ms`) **o** agotamiento de la frontera del modelo secuencial abstracto sin certificado de imposibilidad independiente del tiempo (`abstract_model_exhausted_no_proof`). Nunca clasifica falsamente como `UNSOLVABLE` un nivel cuya resolución pueda depender de concurrencia o temporización omitida. |

### Separación transparente de tiempos
`_make_result()` reporta por separado:
- `search_ms`: tiempo efectivo de búsqueda acotado estrictamente por `max_time_ms`.
- `verify_ms`: tiempo de reproducción independiente sobre `PuzzleSession` + `TrafficAuditor`.
- `elapsed_ms`: suma total (`search_ms + verify_ms`).

---

## 4. Verificación independiente en `PuzzleSession` real

`PuzzleSolver.verify_solution_on_real_session(level_data, moves)` instancia desde cero un `PuzzleSession` y un `TrafficAuditor`:

- Aplica cada vehículo de `moves` usando `session.tap_vehicle()` con espera legal cuando el tráfico o la extracción están activos.
- Ejecuta `session.step_fixed(1.0 / 30.0)` y `auditor.audit_tick(session, tick)` en cada tick.
- Exige simultáneamente: `state == VICTORY`, `sim.total_particles == 0`, `total_collected_particles == initial_total_particles`, `auditor.collisions.is_empty()` y `not session.has_technical_traffic_stall()`.

También expone `PuzzleSolver.find_defeat_trap(level_data)` para identificar secuencias legales que saturan las 5 bahías y verifican `SessionState.DEFEAT` en un `PuzzleSession` real.

---

## 5. Uso por línea de comandos (reproducible)

```powershell
# Benchmark de solver + dificultad en todos los niveles jugables
Godot_v4.8-stable_win64_console.exe --headless --path . -s tools/benchmark_m4_solver.gd

# Exportación completa de métricas (JSON + CSV) y auditoría real de los 20 niveles
Godot_v4.8-stable_win64_console.exe --headless --path . -s tools/export_level_metrics.gd
```
