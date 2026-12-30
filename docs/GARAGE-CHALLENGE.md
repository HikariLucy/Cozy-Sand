# Cozy Sand — El Garaje de Camila (*Garage Challenge*, M9)

**Estado:** **Implementado y verificado en M9 (`v0.10.0-m9`, `versionCode=19`)** — 100 desafíos originales jugables a lo largo de los 10 destinos temáticos, alcanzando **200 niveles jugables totales** junto a *Aventura de Arena*.

---

## 1. Identidad y Principios del Modo

**El Garaje de Camila** es un modo independiente de rompecabezas de vehículos deslizantes espaciales enfocado en ayudar a Camila a sacar su auto de los 10 estacionamientos y talleres de su viaje:

- **100 % offline y 100 % gratuito:** cero anuncios, cero micropagos, cero vidas limitadas, cero cronómetros ni derrota por superar movimientos.
- **Experiencia relajante pero profunda:** deshacer, rehacer, reiniciar y pistas progresivas ilimitadas gratuitas en todo momento.
- **Vehículo protagonista inconfundible:** el auto de Camila se distingue tanto por su acabado rojo cereza/coral como por señales independientes del color (medallón de cerezas/accesorio temático de techo, chevrón dorado frontal y aura cálida).

---

## 2. Reglas Oficiales y Convención Exacta de Movimientos

Definidas en una única fuente de verdad ([`GarageRules`](../scripts/garage/garage_rules.gd)) compartida por `GarageBoard`, `GarageSession`, `GarageSolver`, HUD y modales:

1. **Tableros:** cuadrícula discreta `6×6` (Capítulos 1–5 y transición Cap. 6) y `7×7` (Capítulos 6–10), con obstáculos fijos (bolardos temáticos) introducidos gradualmente desde el Capítulo 4 (`G031`).
2. **Deslizamiento en eje:** cada vehículo (longitud `2` o `3`) se desliza bidireccionalmente sobre su eje longitudinal (`H` o `V`) sin girar ni atravesar vehículos, obstáculos ni bordes del tablero.
3. **Contabilización de movimientos:**
   - Todo desplazamiento continuo de `>= 1` casilla cuenta exactamente como **`1` movimiento** (deslizar `1` o `4` casillas en un solo gesto equivale a `1` movimiento).
   - Tocar sin desplazar, chocar con un bloqueador con desplazamiento `0` o regresar a la casilla original antes de soltar cuenta como **`0` movimientos**.
4. **Convención exacta de salida final:** ningún nivel comienza ya resuelto. La victoria se activa en el instante exacto en que el vehículo protagonista de Camila desliza hasta la puerta de salida derecha (`hero.col + hero.length == grid_w` en `exit_row`) con camino despejado; ese deslizamiento dispara la animación de salida celebratoria y cuenta como el movimiento final (`+1`). **El solver BFS exacto y el contador de partida usan exactamente el mismo predicado de meta.**

---

## 3. Arquitectura Independiente (`scripts/garage/`)

*El Garaje de Camila* está completamente desacoplado de *Aventura de Arena* (`PuzzleSession`, `SandSimulation`, `VehicleBlocker`): no carga simulación granular ni subviewports 3D de Arcade mientras está activo.

| Capa | Módulos | Responsabilidad |
| :--- | :--- | :--- |
| **Estado y reglas headless** | `garage_vehicle.gd`, `garage_move.gd`, `garage_rules.gd`, `garage_level_data.gd`, `garage_board.gd`, `garage_session.gd` | Cuadrícula compacta `PackedInt32Array`, validación de colisiones/obstáculos, contador exacto, deshacer/rehacer, reinicio y serialización de partida en curso para reanudación en Android. |
| **Solver y pistas** | `garage_solver.gd`, `garage_hint_system.gd` | BFS exacto empaquetado en 64 bits + verificador A* admisible + pistas progresivas en 3 etapas desde cualquier estado arbitrario con cancelación instantánea. |
| **Campaña y auditoría offline** | `garage_generator.gd`, `garage_validator.gd`, `garage_difficulty_analyzer.gd`, `garage_level_catalog.gd` | Generación offline por BFS inverso + hill-climbing genético, catálogo estático versionado (`resources/garage_levels/garage_levels.json`, `100` niveles únicos). |
| **Presentación y tacto Android** | `garage_board_view.gd`, `garage_level.gd`, `garage_hud.gd`, `garage_tutorial.gd`, `garage_victory_modal.gd`, `garage_level_select.gd` | Arrastre continuo con bloqueo de multitouch accidental, snap amortiguado de `115 ms`, compresión de choque, soporte **Pixel Art Premium** (`Sprite2D` + shader GPU) y **Miniatura 3D**, `CanvasLayer` estricto sin superposiciones sobre modales. |
| **Progresión y persistencia** | `garage_progression.gd`, `save_manager.gd` (`garage_challenge`), `cosmetic_catalog.gd`, `achievement_catalog.gd` | Medallas Bronce/Plata/Oro (protección monotónica), XP anti-farm, 20 logros nuevos, 11 diseños de auto protagonista y reconocimiento **«La gran viajera» (200/200)**. |

---

## 4. Sistema de Medallas

- **Bronce:** completar el desafío en cualquier cantidad de movimientos.
- **Plata:** completar en `<= optimal_moves + max(2, ceil(optimal_moves × 0.25))` movimientos.
- **Oro:** completar en exactamente `optimal_moves` movimientos (óptimo matemático demostrado por BFS y verificado por A*).
- Una medalla inferior obtenida al repetir un nivel **nunca** reemplaza una medalla superior ya conquistada. El desbloqueo del siguiente nivel solo exige completar el desafío (nunca obliga a sacar Oro).
