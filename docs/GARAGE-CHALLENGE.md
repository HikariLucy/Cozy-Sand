# Cozy Sand — Diseño Técnico de Preparación: Modo *Garage Challenge* (M9)

> **Estado en M3:** **Documentación y arquitectura preparatoria solamente.** No se ha implementado jugabilidad ni botones ficticios en la interfaz (cumpliendo la Sección 12 de M3). El desarrollo completo corresponde al hito **M9 — Garage Challenge**, una vez consolidado el solver y editor en M4.

---

## 1. Concepto y diferenciación respecto al modo Arcade

Mientras **Arcade** combina estacionamiento de salida unidireccional, estación de 5 espacios y recolección granular de arena multicolor, **Garage Challenge** es un **modo independiente de rompecabezas de vehículos deslizantes** enfocado en la planificación espacial pura y la minimización de movimientos:

- **Tablero:** cuadrícula acotada de garaje/estacionamiento estilizado (`6×6` inicial, escalable a `7×7` u obstáculos fijos) con una única puerta de salida lateral marcada claramente.
- **Movimiento bidireccional sobre eje:** cada vehículo puede deslizarse **hacia adelante o hacia atrás** a lo largo de su propio eje longitudinal (horizontal o vertical) sin girar ni atravesar otros vehículos ni columnas/obstáculos.
- **Objetivo:** despejar el paso y sacar el **vehículo especial de Camila** (p. ej. un auto rojo cereza con diseño exclusivo) por la salida.
- **Evaluación por eficiencia:**
  - Contador de movimientos exactos (un desplazamiento continuo cuenta como `1` movimiento).
  - **Tres medallas** (Bronce / Plata / Oro) basadas en la distancia respecto al óptimo calculado por un **solver BFS/A\*** exacto en M4/M9.
  - **Pistas 100% gratuitas** calculadas localmente por el solver offline (cero anuncios, cero monedas de pago).
- **Originalidad absoluta:** todos los niveles, arte, interfaz y soluciones serán **100% originales** (nunca copiar tableros, nombres ni recursos de *Professor Layton* ni otros títulos).

---

## 2. Separación estricta de reglas y reutilización de recursos

Para evitar acoplamiento con `PuzzleSession` (Arcade) y maximizar la reutilización de activos 3D:

| Capa | Reutilizada desde Arcade | Propia e independiente de *Garage Challenge* |
| :--- | :--- | :--- |
| **Modelos y materiales 3D** | `StylizedVehicle3D`, `SandColorPalette`, iluminación `gl_compatibility` y sombras de contacto | Malla especial opcional para el auto protagonista de Camila y paredes/pilares de garaje |
| **Temas visuales** | Temas de los destinos (`DestinationCatalog`) para ambientar los garajes | Decoración temática de garaje costero/jardín/montaña |
| **Lógica pura (headless)** | `VehicleSpec` (dimensiones de carrocería) | `GarageBoard` y `GarageSession` dedicados (reglas de deslizamiento en cuadrícula discreta, historial Undo, contador de movimientos, detección de victoria) |
| **Solver y validación** | Infraestructura de pruebas `tests/run_tests.gd` | Solver BFS exacto por estado de tablero para garantizar solvencia, par óptimo (`gold_moves`) y pistas gratuitas |
| **Persistencia (`SaveManager` v2)** | Archivo offline `user://cozy_sand_save.json` | Clave independiente `"garage_challenge"` (`completed_puzzles`, `best_moves`, `medals`) — ya reservada en `SaveManager` v2 sin mezclar progreso de Arcade |

---

## 3. Propuesta de recompensas futuras sin monetización (M8–M9)

- **Cosméticos de vehículos desbloqueables jugando:** patrones veraniegos (rayas náuticas, cerezas de Camila, pegatinas de flores/estrellas) otorgados por completar capítulos o alcanzar hitos de medallas de oro.
- **Decoración desbloqueable:** pequeños adornos en el menú principal y marcos alternativos para el cuadro de arena.
- **Regla inmutable:** ninguna recompensa altera las reglas físicas ni permite evitar/saltar una derrota en Arcade.
