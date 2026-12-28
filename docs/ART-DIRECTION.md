# Cozy Sand — Dirección de Arte

> **Estado:** Guía de identidad visual (M0 utiliza geometría y texturas procedurales provisionales alineadas con la paleta pastel; el arte final de producción corresponde a **M5**).

---

## 1. Pilares visuales

1. **Cozy & Kawaii:** formas redondeadas, proporciones amigables, cero agresividad visual, sensación de juguete artesanal y calma.
2. **Legibilidad instantánea (Puzzle-first):** cada color de arena y su vehículo correspondiente deben distinguirse de inmediato sin ambigüedad, incluso en pantallas pequeñas o con iluminación ambiental alta.
3. **Contraste suave, nunca apagado:** fondos cálidos crema/lino (`#FAF4EC`, `#F1E6D6`) que hacen resaltar los colores pastel saturados de la arena y los vehículos.
4. **Cohesión 2D + 3D:** aunque la arena es 2D y los vehículos son 3D, ambos comparten paleta, iluminación cálida y bordes limpios para sentirse parte del mismo mundo físico.

---

## 2. Paleta de colores base (Implementada en `AppConfig` para M0)

| ID | Nombre | Hex base | Uso principal |
| :--- | :--- | :--- | :--- |
| `0` | Vacío / Fondo marco | `#FFF8F0` | Interior del marco de arena |
| `1` | **Rosa Fresa** (`STRAWBERRY`) | `#F48FB1` | Arena y vehículos rosa pastel |
| `2` | **Cielo Menta** (`SKY`) | `#81D4FA` | Arena y vehículos azul cielo |
| `3` | **Limón Crema** (`LEMON`) | `#FFE082` | Arena y vehículos amarillo mantequilla |
| `4` | **Menta Suave** (`MINT`) | `#80CBC4` | Arena y vehículos verde menta |
| `5` | **Lavanda** (`LAVENDER`) | `#CE93D8` | Arena y vehículos lila pastel |
| `6` | **Durazno** (`PEACH`) | `#FFAB91` | Arena y vehículos coral/melocotón |

> **Variación orgánica de grano (Implementado en M0):** cada partícula de arena recibe un micro-matiz determinista (±4% de luminancia) calculado desde su variación de textura para evitar bloques planos artificiales y dar textura granular real.

---

## 3. Vehículos 3D y cámara ortográfica

- **Proyección:** `Camera3D` ortográfica con ángulo isométrico-elevado suave (~50°–55° de inclinación) que muestra simultáneamente el techo (flecha direccional clara), el parabrisas y el volumen lateral de cada vehículo.
- **Silueta diferenciada:**
  - **Auto pequeño:** compacto, cabina centrada, corto.
  - **Minibús:** carrocería media tipo furgoneta kawaii, ventanas laterales dobles.
  - **Bus largo:** carrocería alargada, múltiples ventanas y techo despejado con flecha prominente.
- **Flecha direccional:** contrastada (blanco crema con borde suave o tono crema oscuro sobre colores claros) en el techo de cada vehículo para que la dirección de salida nunca genere dudas.
- **Iluminación móvil:** luz direccional cálida única con sombras suaves ligeras + luz ambiental hemisférica pastel (`WorldEnvironment`), evitando posprocesado costoso (sin SSAO/SSR/Volumetric Fog) para preservar rendimiento en Compatibility / Android.

---

## 4. Interfaz de usuario (Control)

- Tarjetas y botones con esquinas redondeadas, bordes suaves color cacao claro (`#D7C4B0`), texto oscuro cálido (`#4A3B32`) con alto contraste WCAG AA.
- Jerarquía clara: el área de juego ocupa el protagonismo visual; los botones de utilidad son discretos y accesibles con el pulgar.
- En M0, los laboratorios técnicos incluyen controles de diagnóstico claros pero organizados sobre el mismo lenguaje visual pastel.
