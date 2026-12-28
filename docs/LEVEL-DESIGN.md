# Cozy Sand — Diseño de Niveles y Puzzles

> **Estado:** Especificación y contrato base de recurso `LevelDefinition` preparados en M0; motor de puzzles completo en **M2**, solver automático en **M4** y campaña en **M7**.

---

## 1. Filosofía: puzzles auténticos, nunca "tap al azar"

Un fallo crítico del prototipo web anterior fue permitir niveles que se resolvían tocando vehículos aleatoriamente sin pensar. En Cozy Sand todo nivel debe cumplir:

1. **Dependencia real de orden:** retirar un vehículo demasiado pronto cuando su color aún está enterrado en la ilustración ocupa uno de los 5 espacios de la estación y puede provocar bloqueo (*deadlock*).
2. **Interbloqueo espacial comprensible:** los autos, minibuses y buses se bloquean entre sí de forma legible mediante sus flechas direccionales y tamaños diferenciados.
3. **Alineación entre masa de arena y capacidad vehicular:** la suma de capacidades de vehículos de cada color debe cubrir exactamente la cantidad de arena de ese color en la ilustración (con tolerancia controlada para granos residuales definida en M3/M4).
4. **Solucionabilidad garantizada:** en M4, cada nivel será validado por un solver determinista que verifique que existe al menos una secuencia ganadora sin bloqueos imposibles y mida su índice de ramificación estratégica.

---

## 2. Separación de datos y motor

Cada nivel se almacena como un recurso independiente (`LevelDefinition`, `scripts/levels/level_definition.gd`, serializable como `.tres` o datos JSON/recurso en `resources/levels/`):

- **Metadatos:** `level_id`, `display_name`, `difficulty_tier`, `station_slots` (por defecto `5`).
- **Ilustración granular:** referencia a mapa de colores o generador parametrizado + resolución de simulación + paleta de colores.
- **Configuración del estacionamiento:** lista de definiciones de vehículos (`id`, `vehicle_type`, `color_id`, `grid_position`, `direction`, `capacity`) y obstáculos fijos si los hay.

El motor de juego lee estos recursos sin lógica específica por nivel.

---

## 3. Ilustración de prueba en M0

Para validar el laboratorio **M0.3 (Granular Physics Playground)** sin depender de assets externos ni de la campaña final, `SandArtworkGenerator` construye una ilustración original pastel procedural (un motivo cozy de **helado kawaii en cono / capas pastel con cielo y nube** en 6 colores diferenciados) escalable a distintas resoluciones de prueba (`10k`, `25k`, `50k`, `100k` partículas objetivo) con semilla reproducible.
