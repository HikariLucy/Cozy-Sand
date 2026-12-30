# Informe de Curva de Dificultad y Auditoría — Cozy Sand (100 Niveles)

Análisis cuantitativo completo de la campaña Arcade (Niveles 1–100, 10 Destinos), generado con `DifficultyAnalyzer` y verificado sobre `PuzzleSession` real + `TrafficAuditor`.

## 1. Resumen Global

| Métrica | Resultado |
|---|---|
| Niveles auditados | **100 / 100** |
| Validación estructural (`LevelValidator`) | **100 / 100** |
| Victorias reales con 0 colisiones / 0 bloqueos | **100 / 100** |
| Ticks físicos verificados | **222424** (Colisiones: `0`, Bloqueos técnicos: `0`) |
| Distribución de Tiers | Relajante: **20** • Estratégico: **43** • Difícil: **35** • Experto: **2** |

## 2. Curva por Destino (Progresión y Ritmo de Descanso)

| Destino | Niveles | Veh. prom. | Score prom. | Min–Max | Azar prom. | Presión bahías prom. | Prof. dep. prom. | Est. prom. |
|---|---|--:|--:|---|--:|--:|--:|--:|
| 1. Playa de las Cerezas | 1–10 | 19.8 | **51.1** | 34.0–58.5 | 18.4% | 3.9/5 | 2.1 | 91s |
| 2. Bosque de las Luciérnagas | 11–20 | 15.8 | **53.3** | 27.4–70.4 | 26.6% | 4.0/5 | 2.6 | 99s |
| 3. Jardín de Sakura | 21–30 | 15.7 | **52.2** | 31.9–65.2 | 21.8% | 4.1/5 | 3.0 | 85s |
| 4. Pueblo de los Dulces | 31–40 | 16.6 | **53.2** | 26.5–62.6 | 16.7% | 4.2/5 | 2.5 | 100s |
| 5. Alpes Nevados | 41–50 | 16.8 | **54.7** | 42.7–63.9 | 10.1% | 4.3/5 | 2.6 | 99s |
| 6. Valle de los Girasoles | 51–60 | 15.8 | **53.0** | 43.0–63.8 | 8.4% | 4.2/5 | 2.1 | 91s |
| 7. Oasis Dorado | 61–70 | 17.6 | **52.9** | 40.1–69.1 | 15.0% | 3.9/5 | 2.9 | 96s |
| 8. Ciudad de los Faroles | 71–80 | 16.8 | **56.0** | 44.0–64.3 | 8.4% | 4.0/5 | 2.6 | 96s |
| 9. Islas de las Nubes | 81–90 | 17.1 | **52.9** | 42.4–67.2 | 11.7% | 3.7/5 | 2.9 | 109s |
| 10. Hogar, dulce hogar | 91–100 | 17.0 | **55.8** | 43.2–67.3 | 8.5% | 4.1/5 | 2.6 | 111s |

## 3. Auditoría de Niveles Atípicos (Triviales, Extremos o Repetitivos)

### 3.1 Niveles potencialmente triviales (`random_win_rate >= 70%`, excl. Nivel 1 tutorial)
- **L016 Cabaña del Bosque** (Bosque de las Luciérnagas): `rnd=100%`, `score=27.4` — candidato a endurecer en una futura iteración de balanceo (conservado sin alterar su solución verificada en M7).
- **L027 Taza de Té Matcha** (Jardín de Sakura): `rnd=100%`, `score=31.9` — candidato a endurecer en una futura iteración de balanceo (conservado sin alterar su solución verificada en M7).
- **L039 Casita de Dulces** (Pueblo de los Dulces): `rnd=100%`, `score=26.5` — candidato a endurecer en una futura iteración de balanceo (conservado sin alterar su solución verificada en M7).

### 3.2 Niveles de máxima exigencia (`difficulty_score >= 78.0`)
- Ningún nivel presenta una dificultad desproporcionada (`>= 78.0`); el techo de la campaña permanece accesible y justo.

### 3.3 Variedad estructural (Arquetipos y firmas de tablero)
- Se detectaron **84 firmas estructurales distintas** (`vehículos × orientaciones × profundidad × presión`) entre los 100 niveles.
- Los niveles 51–100 incorporan los 5 arquetipos espaciales (`standard`, `diagonal_diamond`, `courtyard_lock`, `twin_artery`, `layered_fortress`) alternando picos de desafío (niveles x5, x7, x9, x0) con niveles de respiro estratégicos (niveles x4, x6, x8).
- Los niveles 1–50 conservan intactos sus identificadores, recompensas y secuencias solución verificadas.

