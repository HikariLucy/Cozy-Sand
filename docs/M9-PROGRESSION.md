# Cozy Sand — Economía de Experiencia y Progresión Unificada (M9)

Generado de forma reproducible mediante `tools/simulate_m9_progression.gd`.

## 1. Extensión Justificada de la Curva (Niveles 1–50 Intactos → Extensión a Nivel 65)

- **Niveles 1–50:** **100 % idénticos a M8** (`47.480 XP` para Nivel 50; ninguna recompensa ni requisito histórico modificado).
- **Extensión 51–65:** Total `MAX_LEVEL = %d` (`%d XP` totales), con nuevos rangos *Maestra de los Dos Caminos* (Nv. 58+) y *La Gran Viajera de los Dos Mundos* (Nv. 65), justificado porque completar ambos modos (200 niveles) supera los `74.000 XP`.
- **Política anti-farm en Garaje:** XP únicamente en primera victoria (`+110 XP`), primera Plata (`+40 XP`), primer Oro (`+65 XP`), mejora genuina de récord (`+25 XP`) y finalización de capítulo (`+300 XP`). Repetir sin mejorar récord ni medalla otorga `0 XP`.

## 2. Simulación Reproducible de los 5 Perfiles de Jugadora

| Perfil Simulado | XP Total | Nivel | Rango | Logros (/64) | Cosméticos (/67) | Observación |
|---|---:|---:|---|---:|---:|---|
| 1. Jugadora nueva — Solo Arcade (100) | 33430 | **Nv. 41** | Maestra Viajera | 37 | 52 | Curva M8 100% preservada |
| 2. Jugadora nueva — Solo Garaje (100) | 30140 | **Nv. 39** | Artesana de la Arena | 21 | 36 | 80 Oro / 20 Plata + 10 autos Camila |
| 3. Alternando ambos modos (200/200) | 63620 | **Nv. 57** | Leyenda de los 10 Horizontes | 56 | 67 | Desbloquea «La gran viajera» |
| 4. Arcade 100% previo → +100 Garaje | 63620 | **Nv. 57** | Leyenda de los 10 Horizontes | 56 | 67 | Sube desde Nv. 41 hasta Nv. 57 |
| 5. Perfil Nivel 50 previo → 100 Oro Garaje | 79770 | **Nv. 64** | Maestra de los Dos Caminos | 57 | 67 | Aprovecha extensión Nv. 51–65 al máximo |

## 3. Catálogo de los 20 Nuevos Logros de «El Garaje de Camila»

| # | ID | Nombre | Meta | XP | Recompensa | Descripción |
|---:|---|---|---:|---:|---|---|
| 1 | `ach_g_first_clear` | **Mi primer estacionamiento** | 1 | +150 | — | Completa tu primer desafío en El Garaje de Camila. |
| 2 | `ach_g_path_clear` | **Camino despejado** | 5 | +180 | — | Supera 5 desafíos únicos en El Garaje de Camila. |
| 3 | `ach_g_ten_clears` | **Diez desafíos completados** | 10 | +220 | — | Supera 10 desafíos únicos del Garaje. |
| 4 | `ach_g_twentyfive` | **Un cuarto de garaje** | 25 | +280 | — | Supera 25 desafíos únicos del Garaje. |
| 5 | `ach_g_fifty_clears` | **Cincuenta desafíos completados** | 50 | +380 | — | Supera 50 desafíos únicos en El Garaje de Camila. |
| 6 | `ach_g_seventyfive` | **Experta en maniobras** | 75 | +450 | — | Supera 75 desafíos únicos del Garaje. |
| 7 | `ach_g_master` | **Maestra del Garaje** | 100 | +650 | — | Completa los 100 desafíos de El Garaje de Camila. |
| 8 | `ach_g_first_gold` | **Primera medalla de Oro** | 1 | +180 | — | Consigue tu primera medalla de Oro con movimientos óptimos. |
| 9 | `ach_g_gold_10` | **Diez medallas de Oro** | 10 | +260 | — | Consigue 10 medallas de Oro en El Garaje de Camila. |
| 10 | `ach_g_gold_25` | **Brillo dorado** | 25 | +360 | — | Consigue 25 medallas de Oro en desafíos del Garaje. |
| 11 | `ach_g_gold_50` | **Cincuenta medallas de Oro** | 50 | +480 | — | Consigue 50 medallas de Oro en El Garaje de Camila. |
| 12 | `ach_g_gold_100` | **Cien medallas de Oro** | 100 | +800 | — | Consigue la medalla de Oro en los 100 desafíos del Garaje. |
| 13 | `ach_g_no_hints_10` | **Sin pedir ayuda** | 10 | +250 | — | Completa 10 desafíos del Garaje sin utilizar pistas. |
| 14 | `ach_g_first_try` | **A la primera** | 1 | +200 | — | Supera un desafío sin deshacer, reiniciar ni usar pistas. |
| 15 | `ach_g_backup_art` | **El arte de retroceder** | 1 | +220 | — | Resuelve un desafío haciendo retroceder el auto de Camila para abrir paso. |
| 16 | `ach_g_perfect_exit` | **Una salida perfecta** | 1 | +260 | — | Consigue Medalla de Oro en un desafío sin usar pistas ni deshacer. |
| 17 | `ach_g_collector` | **Coleccionista de vehículos** | 5 | +320 | — | Desbloquea 5 diseños especiales de la colección El Garaje de Camila. |
| 18 | `ach_g_ten_garages` | **Los diez garajes** | 10 | +600 | — | Completa los 10 capítulos temáticos de El Garaje de Camila. |
| 19 | `ach_g_home_again` | **De regreso a casa** | 1 | +550 | — | Completa el desafío final G100: Todos los caminos a casa. |
| 20 | `ach_g_grand_200` | **La gran viajera** | 200 | +1000 | title_grand_traveler | Completa los 200 niveles de Cozy Sand (100 Aventura de Arena + 100 Garaje). |

