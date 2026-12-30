# Cozy Sand — Solver Exacto y Sistema de Pistas de «El Garaje de Camila» (M9)

Documentación técnica del motor matemático de resolución de [`scripts/garage/garage_solver.gd`](../scripts/garage/garage_solver.gd) y [`scripts/garage/garage_hint_system.gd`](../scripts/garage/garage_hint_system.gd).

---

## 1. Representación Compacta de Estados (Cero Asignaciones en Bucle)

Para resolver tableros `6×6` y `7×7` en milisegundos en GDScript puro (tanto offline como para pistas en vivo en Android):

1. **Empaquetado de estado en un único `int` de 64 bits (`state_key`):**
   - Cada vehículo se desplaza exclusivamente sobre un eje discreto en `0..6` (`3` bits por vehículo).
   - Hasta `20` vehículos caben en `60` bits (`< 63` bits con signo): `state_key |= (pos & 7) << (i * 3)`.
   - Usar `int` nativo como clave en `Dictionary` evita completamente la creación de `String` o `PackedByteArray` durante la búsqueda.
2. **Máscara de ocupación de tablero en un único `int` de 64 bits (`occ_mask`):**
   - Un tablero `6×6` usa `36` bits y un tablero `7×7` usa `49` bits (`bit = row * grid_w + col`).
   - Todas las comprobaciones de colisión con vehículos, paredes y obstáculos fijos se resuelven con operaciones de bits (`(occ & (1 << bit)) != 0`) con **cero instancias `GarageBoard`** creadas durante la expansión.

---

## 2. Algoritmo Exacto BFS + Verificador Independiente A*

- **BFS no ponderado exacto (`GarageSolver.solve`):**
  - Expande todos los deslizamientos legales de distancia `delta != 0` con **coste unitario exacto `1`**, coincidiendo 1:1 con la regla de juego (un arrastre continuo de cualquier distancia = `1` movimiento).
  - Garantiza matemáticamente que el primer estado meta encontrado (`hero.col == grid_w - hero.length`) corresponde al **número mínimo real de movimientos (`optimal_moves`)**.
  - Distingue estrictamente cuatro estados de salida:
    - `SOLVED`: solución óptima encontrada y reconstruida paso a paso.
    - `UNSOLVABLE`: cola BFS agotada exhaustivamente sin solución (prueba matemática completa).
    - `UNKNOWN`: límite de presupuesto (`max_states`) alcanzado — **nunca declara imposible un tablero cuya búsqueda fue interrumpida**.
    - `INVALID`: tablero con superposiciones, fuera de límites o sin protagonista válido.
- **Verificador independiente A* (`GarageSolver.solve_astar_verify`):**
  - Utiliza una cola de prioridad por cubetas (`f = g + h`) con la heurística matemáticamente admisible:
    `h(s) = 0` si el protagonista está en la salida; en caso contrario `h(s) = 1 + número de vehículos/obstáculos distintos en la fila de salida delante del protagonista`.
  - Como cada bloqueador en la fila de salida debe moverse al menos una vez (`>= 1`) y el protagonista al menos una vez (`>= 1`), `h(s) <= h*(s)` siempre.
  - En la auditoría independiente sobre los **100 desafíos**, BFS y A* coincidieron **`100 / 100`** en el óptimo exacto (`0` discrepancias).

---

## 3. Pistas Gratuitas Progresivas en 3 Etapas y Procesamiento Incremental

[`GarageHintSystem`](../scripts/garage/garage_hint_system.gd) resuelve siempre desde el **estado actual arbitrario** del tablero (incluso si la jugadora se desvió completamente de la solución inicial):

1. **Etapa 1:** resalta con un halo dorado pulsante el vehículo recomendado.
2. **Etapa 2 (mismo estado):** dibuja la silueta fantasma de destino, flecha direccional exacta y cantidad de movimientos restantes.
3. **Etapa 3 (mismo estado):** habilita el botón explícito **«Mover»** para ejecutar el paso sugerido solo tras confirmación manual.
4. **Cancelación segura y ejecución incremental (`SolverJob.step_chunk`):** avanza en bloques de `3.500` expansiones por fotograma sin congelar el hilo principal Android; si la jugadora mueve, deshace o reinicia, `on_board_changed()` cancela y descarta de inmediato cualquier búsqueda obsoleta.

---

## 4. Benchmarks Reales del Solver y Pistas (100 Niveles)

Ejecutado en escritorio (`tools/benchmark_garage_solver.gd`, Godot `4.8-stable` headless):

| Operación (100 niveles) | Promedio | Mediana (p50) | p95 | Máximo | Estados Prom. | Memoria Pico |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: |
| **BFS Exacto (inicio)** | `38,31 ms` | `19,08 ms` | `131,57 ms` | `226,47 ms` | `2.246` | `785,6 KB` |
| **A* Admisible (verificación)** | `65,54 ms` | `29,33 ms` | `252,57 ms` | `433,00 ms` | `1.786` | — |
| **Pistas en estado arbitrario (`n=100`)** | **`38,87 ms`** | **`18,89 ms`** | **`123,31 ms`** | **`207,56 ms`** | — | — |
