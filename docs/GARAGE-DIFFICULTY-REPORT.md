# Cozy Sand — Informe de Dificultad y Calidad de los 100 Desafíos del Garaje (M9)

Generado desde la auditoría BFS exacta sobre los 100 niveles versionados (`resources/garage_levels/garage_levels.json`).

## 1. Distribución por Categoría de Dificultad

| Categoría | Cantidad |
|---|---:|
| Introductorio | **8** |
| Relajante | **13** |
| Estratégico | **26** |
| Desafiante | **41** |
| Maestro | **12** |

## 2. Curva Progresiva por Capítulo (10 Destinos · 100 Desafíos)

| Capítulo | Destino | Tableros | Movs. Óptimos (Min–Max / Prom.) | Veh. Prom. | Obs. Totales | Estados BFS Prom. |
|---:|---|---|---:|---:|---:|---:|
| 1 | Playa de las Cerezas | 6x6 (10) | 2–6 (4.0) | 6.3 | 0 | 117 |
| 2 | Bosque de las Luciérnagas | 6x6 (10) | 6–10 (7.7) | 9.3 | 0 | 1257 |
| 3 | Jardín de Sakura | 6x6 (10) | 7–14 (10.7) | 11.0 | 0 | 987 |
| 4 | Pueblo de los Dulces | 6x6 (10) | 9–17 (12.6) | 10.7 | 15 | 1487 |
| 5 | Alpes Nevados | 6x6 (10) | 12–19 (15.7) | 12.0 | 5 | 1016 |
| 6 | Valle de los Girasoles | 6x6 (3), 7x7 (7) | 13–21 (17.0) | 14.7 | 14 | 2392 |
| 7 | Oasis Dorado | 7x7 (10) | 16–24 (18.4) | 15.9 | 20 | 4529 |
| 8 | Ciudad de los Faroles | 7x7 (10) | 15–23 (19.3) | 15.8 | 20 | 4705 |
| 9 | Islas de las Nubes | 7x7 (10) | 17–25 (21.4) | 16.0 | 20 | 3667 |
| 10 | Hogar, dulce hogar | 7x7 (10) | 16–30 (21.6) | 15.8 | 20 | 2306 |

## 3. Integridad y Unicidad Estructural

- **Firmas estructurales únicas (invariantes a permutación de color):** `100 / 100` (`0` duplicados).
- **Fórmula de Medalla de Plata verificada:** `optimal_moves + max(2, ceil(optimal_moves * 0.25))` — otorga margen acogedor en niveles iniciales (`+2` a `+3`) y holgura justa en niveles avanzados (`+5` a `+9`).

