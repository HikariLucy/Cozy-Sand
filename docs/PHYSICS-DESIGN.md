# Cozy Sand — Diseño de Física Granular

> **Estado:** Algoritmo base implementado en M0 (`scripts/sand/sand_simulation.gd` y `scripts/sand/sand_renderer.gd`); optimizaciones de producción, succión selectiva por color y física avanzada planificadas para **M1**.

---

## 1. Principios de diseño de la arena

Uno de los principales problemas del prototipo web anterior fue una arena **excesivamente rápida** que desaparecía de golpe y arruinaba la sensación táctil/ASMR. En Cozy Sand la física granular debe ser:

1. **Progresiva y placentera:** los granos caen y se deslizan a un ritmo legible, formando embudos y taludes naturales.
2. **Estrictamente conservativa:** ninguna partícula desaparece ni se duplica durante la simulación (salvo cuando abandona explícitamente una abertura de drenaje controlada, contabilizándose en `drained_particles`).
3. **Determinista:** para una misma configuración inicial y semilla (`rng_seed`), la evolución paso a paso es idéntica entre ejecuciones.
4. **Desacoplada del framerate y del renderizado:** avanza mediante acumulador de tiempo fijo (`fixed_dt`) regulable por `speed_scale` y opera en memoria pura (`PackedByteArray`) sin dependencia de nodos visuales.
5. **Eficiente para móvil:** cero nodos `RigidBody2D` por grano.

---

## 2. Representación de datos (Implementado en M0)

La simulación opera sobre una cuadrícula discreta de dimensiones `width × height`:

- `cells: PackedByteArray` (`width * height` bytes):
  - `0`: celda vacía.
  - `1..254`: ID de color de una partícula móvil de arena.
  - `255` (`CELL_SOLID`): límite sólido inmóvil (paredes, suelo, marcos, obstáculos internos).
- `shades: PackedByteArray` (`width * height` bytes):
  - Variación tonal determinista (`0..255`) que viaja junto con cada grano cuando se mueve, dando textura granular viva y coherente (el grano conserva su matiz al caer, en lugar de parpadear por coordenadas fijas).

---

## 3. Reglas del autómata celular (Implementado en M0)

En cada `step()`:

1. **Drenaje controlado por abertura inferior (opcional / regulable):**
   - Si la compuerta inferior está abierta (`outlet_open == true`), se extraen hasta `drain_rate_per_tick` partículas de la fila sobre la abertura (`y = height - 2`, dentro del rango `[outlet_x_start, outlet_x_end]`), incrementando `drained_particles`.
   - Este caudal controlado evita que toda la ilustración colapse o desaparezca instantáneamente.
2. **Recorrido de abajo hacia arriba (`y = height - 2` hasta `0`):**
   - Para evitar sesgo direccional hacia izquierda o derecha, el orden horizontal de barrido se alterna en cada fila/tick (o mediante paridad determinista del RNG con semilla).
3. **Reglas de movimiento por grano móvil (`1..254`):**
   - **Gravedad vertical:** si `(x, y + 1)` está vacía (`0`), el grano cae verticalmente a `(x, y + 1)`.
   - **Desplazamiento diagonal (ángulo de reposo):** si `(x, y + 1)` está ocupada, se prueba `(x - 1, y + 1)` y `(x + 1, y + 1)` en orden pseudoaleatorio determinista (semilla del RNG). Si una diagonal está vacía, el grano se desliza hacia allí.
   - **Límites sólidos:** las celdas `255` (`CELL_SOLID`) y los bordes de la cuadrícula bloquean cualquier movimiento.
4. **Seguimiento de actividad:**
   - Se contabilizan `active_particles` (granos que se movieron en el tick) y `total_particles` (granos presentes en la cuadrícula) para diagnóstico y para optimizar futuros barridos por regiones activas (*dirty chunks*) en M1.

---

## 4. Conservación de partículas

La invariante matemática verificada por las pruebas automatizadas es:

$$N_{\text{inicial}} = N_{\text{en\_cuadrícula}} + N_{\text{drenadas}}$$

Cuando la abertura inferior está cerrada (`outlet_open == false`), $N_{\text{drenadas}} = 0$, por lo que $N_{\text{en\_cuadrícula}} = N_{\text{inicial}}$ en todo instante tras cualquier número de ticks, pausas o cambios de velocidad.

---

## 5. Estrategia de renderizado (Implementado en M0)

`SandRenderer` mantiene:
- Un `PackedByteArray` RGBA8 preasignado (`pixel_buffer`, tamaño `width * height * 4`) para evitar asignaciones por frame.
- Una `Image` (`Image.FORMAT_RGBA8`) actualizada desde `pixel_buffer` únicamente cuando `sim.is_dirty` es verdadero.
- Una `ImageTexture` actualizada vía `texture.update(image)` (subida directa a GPU sin recrear el recurso de textura).

---

## 6. Evolución planificada para M1

- Particionado en bloques activos (*dirty chunks / sleeping chunks*) para saltarse regiones en reposo y escalar cómodamente en Android de gama media.
- Comparación de rendimiento GDScript optimizado vs. evaluación de GDExtension/C++ solo si el perfilado real en Android lo justifica.
- Boquillas de succión selectiva por color (conectadas a la estación de 5 vehículos en M3).
- Mejoras visuales de borde, sombreado sutil de profundidad y partículas de polvo ligero al drenar.
