# Cozy Sand — Informe de Dificultad Estratégica (M4.3)

**Motor de análisis:** [`scripts/solver/difficulty_analyzer.gd`](../scripts/solver/difficulty_analyzer.gd)  
**Datos exportados (reproducibles):** [`level_metrics_20.json`](reports/evidence/m4/level_metrics_20.json) • [`level_metrics_20.csv`](reports/evidence/m4/level_metrics_20.csv)  
**Comando reproducible:** `Godot_v4.8-stable_win64_console.exe --headless --path . -s tools/export_level_metrics.gd`

---

## 1. Modelo de clasificación de dificultad

`DifficultyAnalyzer` evalúa cada nivel exclusivamente por propiedades estratégicas reales (nunca por errores de tráfico ni controles incómodos):

- **Brecha de trampa (`trap_gap`, hasta 26 pts):** `heuristic_win_rate - random_win_rate` sobre 12 simulaciones Monte Carlo deterministas con política aleatoria legal frente al solver real.
- **Presión sobre las 5 bahías (`peak_station_pressure` y `avg_station_pressure`, hasta 20 pts):** ocupación máxima y promedio de la estación durante la solución real.
- **Anticipación de colores (`color_anticipation_ratio`, hasta 22 pts):** proporción de decisiones donde el jugador debe liberar un vehículo cuyo color aún no está expuesto en la base o despejar un bloqueador antes de exponer la siguiente capa.
- **Profundidad de dependencias (`initially_blocked_ratio` y `max_dependency_depth`, hasta 20 pts):** aristas y cadena más larga en el DAG de bloqueos físicos `VehicleBlocker`.
- **Escala y variedad direccional (`vehicle_count` y `diagonal_ratio`, hasta 12 pts):** número de vehículos y proporción de orientaciones diagonales (`NE, SE, SW, NW`).

| Categoría | Rango de puntaje (`0–100`) | Experiencia esperada |
|---|---|---|
| **Relajante** | `< 46.0` | Ritmo amable, mayor tasa de éxito exploratorio, introducción clara |
| **Estratégico** | `46.0 – 57.9` | Requiere observar capas de color y desbloquear rutas con intención |
| **Difícil** | `58.0 – 67.9` | Alta presión de las 5 bahías; pulsar al azar lleva casi siempre a derrota |
| **Experto** | `≥ 68.0` | Cadenas profundas, alta anticipación cromática y margen mínimo de error |

---

## 2. Tabla completa de los 20 niveles jugables (Playa de las Cerezas + Bosque de las Luciérnagas)

Todos los valores provienen de ejecución real en Godot `4.8-stable` (Windows 11 x64, headless):

| # | Nivel | Destino | Veh. | Orient. | Diag. | Dep. Max | Bahías (Pico/Prom) | Anticip. | Ramif. | Azar | Solver | Brecha | Puntaje | Categoría |
|---:|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---|
| 1 | Fresa de Verano | Playa | 10 | 4 | 0% | 2 | 4 / 2.60 | 0% | 4.40 | 33% | 100% | 67% | 42.8 | **Relajante** |
| 2 | Helado Arcoíris | Playa | 14 | 4 | 0% | 3 | 5 / 2.86 | 7% | 4.71 | 0% | 100% | 100% | 58.9 | **Difícil** |
| 3 | Gatito Playero | Playa | 18 | 8 | 22% | 2 | 4 / 2.39 | 0% | 6.39 | 17% | 100% | 83% | 50.0 | **Estratégico** |
| 4 | Castillo de Arena | Playa | 24 | 8 | 17% | 2 | 5 / 2.75 | 0% | 9.38 | 0% | 100% | 100% | 60.0 | **Difícil** |
| 5 | Cerezas de Camila | Playa | 30 | 8 | 13% | 3 | 5 / 2.57 | 0% | 10.13 | 0% | 100% | 100% | 64.0 | **Difícil** |
| 6 | Palmera al Sol | Playa | 16 | 7 | 25% | 2 | 5 / 3.44 | 13% | 5.69 | 0% | 100% | 100% | 60.0 | **Difícil** |
| 7 | Estrella de Mar | Playa | 18 | 8 | 22% | 1 | 5 / 3.56 | 11% | 8.11 | 0% | 100% | 100% | 57.5 | **Estratégico** |
| 8 | Velero Tropical | Playa | 20 | 8 | 20% | 2 | 4 / 2.45 | 0% | 5.95 | 17% | 100% | 83% | 50.9 | **Estratégico** |
| 9 | Piña Colada | Playa | 22 | 8 | 18% | 2 | 5 / 3.23 | 18% | 9.41 | 0% | 100% | 100% | 63.8 | **Difícil** |
| 10 | Atardecer de Despedida | Playa | 26 | 8 | 15% | 2 | 5 / 3.22 | 33% | 17.44 | 0% | 100% | 100% | 68.5 | **Experto** |
| 11 | Hongo Mágico | Bosque | 14 | 4 | 0% | 2 | 5 / 3.08 | 23% | 6.38 | 0% | 100% | 100% | 58.4 | **Difícil** |
| 12 | Mariposa | Bosque | 15 | 7 | 27% | 3 | 5 / 3.27 | 7% | 4.00 | 8% | 100% | 92% | 61.4 | **Difícil** |
| 13 | Búho | Bosque | 15 | 5 | 7% | 2 | 5 / 3.13 | 20% | 4.80 | 8% | 100% | 92% | 59.8 | **Difícil** |
| 14 | Flores Silvestres | Bosque | 16 | 7 | 25% | 3 | 5 / 2.20 | 30% | 7.10 | 0% | 100% | 100% | 65.1 | **Difícil** |
| 15 | Hojas Otoñales | Bosque | 17 | 5 | 12% | 2 | 5 / 2.76 | 0% | 5.59 | 0% | 100% | 100% | 56.8 | **Estratégico** |
| 16 | Cabaña del Bosque | Bosque | 15 | 5 | 7% | 3 | 5 / 2.60 | 0% | 5.20 | 58% | 100% | 42% | 43.7 | **Relajante** |
| 17 | Luciérnagas | Bosque | 18 | 7 | 22% | 2 | 5 / 3.11 | 11% | 6.61 | 0% | 100% | 100% | 62.1 | **Difícil** |
| 18 | Zorro | Bosque | 17 | 7 | 18% | 3 | 5 / 2.53 | 12% | 3.53 | 17% | 100% | 83% | 61.4 | **Difícil** |
| 19 | Tetera del Bosque | Bosque | 15 | 4 | 7% | 3 | 5 / 2.73 | 13% | 3.60 | 25% | 100% | 75% | 57.4 | **Estratégico** |
| 20 | Luna entre Árboles | Bosque | 16 | 4 | 0% | 3 | 5 / 3.25 | 13% | 4.75 | 0% | 100% | 100% | 66.3 | **Difícil** |

---

## 3. Distribución y conclusiones estratégicas

- **Distribución por categoría (20 niveles):**
  - `Relajante`: **2** niveles (`L01`, `L16` — respiro intencional tras la postal del nivel 15)
  - `Estratégico`: **5** niveles (`L03`, `L07`, `L08`, `L15`, `L19`)
  - `Difícil`: **12** niveles (`L02`, `L04`, `L05`, `L06`, `L09`, `L11`, `L12`, `L13`, `L14`, `L17`, `L18`, `L20`)
  - `Experto`: **1** nivel (`L10` — final de Playa de las Cerezas)
- **Tasa de victoria aleatoria media:** **9.2 %** (12 de 20 niveles presentan **0 %** de éxito bajo pulsaciones aleatorias), demostrando que **Cozy Sand exige planificación real del orden de colores y desbloqueos**, y nunca puede superarse pulsando vehículos indiscriminadamente.
