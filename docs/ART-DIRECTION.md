# Cozy Sand — Guía de Dirección Artística e Identidad Visual (*Cozy Sand Craft*)

> **Dirección visual futura aprobada (2027-01-02):** [Diorama de miniaturas — M10.UI Visual Renaissance](M10-UI-VISUAL-RENAISSANCE.md). Este documento conserva la referencia histórica de las versiones anteriores durante la migración. El nuevo perfil reemplazará el pixel art como presentación principal tras validar la prueba visual y las regresiones.

**Versión:** 2.0 (Iteración *Mobile Game UI & Artistic Identity* — sobre `v0.6.1-m5`)  
**Plataforma principal:** Android vertical (`720×1280` lógico, responsive hasta `20:9` / `1220×2712`)  
**Motor:** Godot `4.8-stable` (`gl_compatibility`, nodos `Control` + componentes vectoriales reutilizables)

---

## 1. Auditoría Visual del Estado Anterior (`v0.6.1-m5`)

Al inspeccionar todas las pantallas reales de `v0.6.1-m5` (`docs/reports/evidence/m5/` y `m5_feel/`), se identificaron los patrones concretos que todavía transmitían apariencia de *aplicación web tematizada* en lugar de un videojuego móvil casual comercial:

1. **Menú Principal apilado como página web:** Contenedor vertical de tarjetas blancas (`PanelContainer`) apiladas sobre franjas planas, dejando bandas vacías arriba y abajo, con barra de pie de página estilo app (`100% Offline • ...`).
2. **Botones e iconografía planos:** Uso de `StyleBoxFlat` de color sólido sin brillo especular superior ni relieve táctil real, apoyado en caracteres Unicode/emoji del sistema (`🗺`, `✉`, `⚙`, `↺`) cuyo trazado varía según el fabricante Android.
3. **Diálogos repetitivos estilo modal web:** Todas las ventanas secundarias (Destinos, Niveles, Ajustes, Diario, Victoria, Derrota) compartían la misma tarjeta blanca rectangular, sin listones ilustrados sobresalientes, sin botones circulares de cierre en esquina y sin animación de entrada/salida.
4. **Selección de niveles estilo formulario:** Cuadrícula de botones rectangulares planos en lugar de un recorrido visual de progreso tipo mapa de viaje con nodos numerados, estrellas y sellos de postal.
5. **HUD de partida estilo barra de herramientas:** Barra superior blanca plana sin botón dedicado de Pausa ni integración material con el marco de madera de la arena.
6. **Ausencia de confirmación ante reinicio de progreso y celebración de victoria estática:** Victoria sin rayos solares animados, sin aparición secuencial de estrellas doradas ni micro-animaciones elásticas.

---

## 2. Identidad Artística Propia: *Cozy Sand Craft*

Cozy Sand combina la calidez táctil de los juegos casuales artesanales (escenarios en miniatura, madera barnizada, pergamino cosido, juguetes coleccionables y arena brillante de colores) con una legibilidad absoluta para el puzzle:

### 2.1. Pilares Materiales
- **Madera Miel Tallada (*Carved Honey Wood*):** Marcos de arena, cabeceras de ventanas, señalética de destinos y medallones (`#C67D3B` base, `#8E4F1D` bisel profundo, `#E8AE68` reflejo superior y remaches dorados `#FFD86B`).
- **Pergamino Cálido Cosido (*Warm Cream Parchment*):** Interior de ventanas y tarjetas de contenido (`#FFF8EA` crema suave con recuadro interior `#F5E6CA` y pespunte cálido `#D8B788`).
- **Botones Táctiles Esmaltados (*Candy-Glaze Tactile Buttons*):** Todo botón interactivo posee 4 capas: sombra suave de apoyo, labio inferior extruido 3D (`5–8 px`), degradado cálido de cara y **reflejo especular curvo superior** (`alpha 0.28`), con deformación *squash & stretch* al pulsar.
- **Cero elementos económicos ajenos:** Nunca introducir monedas, vidas, energía, tiendas ni insignias de monetización. El progreso se representa exclusivamente con **niveles conquistados, estrellas doradas de logro, postales de Camila y distintivos de capítulo**.

### 2.2. Paleta Cromática Cohesiva
- **Arena y Vehículos (Fuente única de verdad — `SandColorPalette`, invariante):**
  - Rosa Fresa (`#F23B6A`), Azul Cielo (`#1A9DF2`), Amarillo Limón (`#FFD21E`), Verde Menta (`#18C478`), Lavanda (`#984CEB`), Naranja Durazno (`#FF7824`).
- **Interfaz *Cozy Craft*:**
  - Texto principal cacao oscuro `#3B2314` (alto contraste sobre crema) y blanco puro `#FFFFFF` con contorno cacao suave (`outline_size = 3–5`) sobre botones de color y listones.
  - Botón CTA principal: Fresa vibrante (`#F23B6A` / labio `#B31D46`) con brillo dorado/crema.
  - Acciones positivas / continuar: Esmeralda menta (`#1EC47C` / labio `#108552`).
  - Navegación / Mapa / Información: Turquesa oceánico (`#1EA8D8` / labio `#106E96`).
  - Cierre / Alerta suave: Coral cálido (`#F05A4E` / labio `#AE2E24`).
  - Logros y Estrellas: Oro solar (`#FFD236` / contorno `#B87312`).

### 2.3. Tipografía
- **Familia única redondeada:** `Fredoka-Variable.ttf` (SIL Open Font License 1.1, `assets/fonts/OFL-Fredoka.txt`).
- **Jerarquía:**
  - Logotipo y cabeceras de listón: Fredoka Bold (`wght=700`, `28–48 px`) con contorno cacao (`outline_size = 4–6`) y sombra proyectada.
  - Botones primarios y nodos de nivel: Fredoka Bold (`20–26 px`) con contorno sutil (`outline_size = 3`).
  - Cuerpo, descripciones y ajustes: Fredoka SemiBold (`wght=600`, `14–18 px`) en cacao oscuro `#3B2314` sin contorno para lectura limpia y descansada.

### 2.4. Iconografía Vectorial Original (`CozyIcons`)
Reemplazo integral de caracteres Unicode/emoji por iconos vectoriales rasterizados en alta resolución (`64×64`, cacheados una sola vez en memoria, cero dependencias externas):
- `play`, `home`, `pause`, `restart`, `settings`, `map`, `diary`, `star_filled`, `star_empty`, `lock`, `close`, `check`, `sand_grains`, `music`, `sound`, `haptic`, `cherry`.

---

## 3. Propuestas y Composición por Pantalla

1. **Menú Principal Inmersivo (Pantalla Completa Viva):**
   - Escenario ilustrado a sangre completa (*full-bleed*) de Camila en el destino activo (*Playa de las Cerezas* o *Bosque de las Luciérnagas*), con marco escénico animado: nubes/sol/olas o luna/luciérnagas en paralaje + **mini-carretera de arena en la base donde pequeños autos de juguete recorren suavemente el paisaje**.
   - Emblema superior en listón de madera y crema **COZY SAND** con cereza emblemática y píldora flotante de capítulo/progreso (estrellas y postales de Camila, sin barras tipo web).
   - Botón central **¡JUGAR!** extra grande, esmaltado y con respiración suave, acompañado por 3 medallones flotantes redondos/pill de **Destinos**, **Diario** y **Ajustes** en la zona inferior cómoda para el pulgar.
2. **HUD de Partida Integrado al Escenario:**
   - Top bar tallada en madera y crema con botón **Pausa** (izquierda), placa central compacta con nombre del nivel + tubo de progreso brillante de arena + 5 faroles de ocupación de bahía, y botones táctiles redondos de **Reiniciar** y **Ajustes** (derecha).
   - Marco de madera con remaches dorados y bisel interior alrededor del cuadro de arena, priorizando al máximo el tablero 3D y la arena `Alta 2×2`.
3. **Mapa de Viaje (Destinos y Selección de Niveles):**
   - Destinos presentados como placas postales ilustradas con muestra ambiental de cada mundo, barra de avance y sellos.
   - Niveles presentados como un **sendero serpenteante de viaje (*Stepping-Stone Path*)** con medallones numerados, estrella dorada en niveles completados, halo pulsante en el nivel actual y sello de postal en los niveles 5 y 10 de cada capítulo.
4. **Pausa, Ajustes y Confirmaciones:**
   - Nuevo menú dedicado de **Pausa** con acceso instantáneo a *Continuar*, *Reiniciar Nivel*, *Ajustes* y *Volver al Menú*.
   - **Diálogo de Confirmación** dedicado antes de reiniciar el progreso guardado (evitando borrados accidentales).
   - Todos los modales usan `CozyModalFrame` con cabecera en listón sobresaliente, botón `X` esmaltado y animación elástica no bloqueante (`CozyUIAnimator`).
5. **Victoria y Derrota:**
   - **Victoria:** Rayos dorados giratorios, listón festivo **¡NIVEL COMPLETADO!**, 3 estrellas doradas que rebotan secuencialmente (`★ ★ ★`), retrato celebratorio de Camila + marco recuerdo de la ilustración de arena completada, confeti cálido y botón prominente *Siguiente Nivel*.
   - **Derrota:** Listón cálido coral **¡ESTACIÓN SATURADA!**, Camila comprensiva en marco polaroid, consejo breve y acciones claras *Reintentar* y *Volver al Inicio* (cero anuncios ni compras).

---

## 4. Arquitectura de Componentes Reutilizables en Godot (`scripts/ui/`)

| Script (`class_name`) | Responsabilidad |
| :--- | :--- |
| `scripts/ui/cozy_icons.gd` (`CozyIcons`) | Biblioteca de 17 iconos vectoriales originales (`64×64`, cacheados en memoria). |
| `scripts/ui/cozy_ui_animator.gd` (`CozyUIAnimator`) | *Squash & stretch* en botones, pop-in/out elástico de modales, pulso CTA, entrada escalonada, sonido y háptica opcional sin bloquear input. |
| `scripts/ui/cozy_craft_widgets.gd` (`CozyCraftWidgets`) | Botones táctiles esmaltados con reflejo especular, listones ilustrados, marcos de madera/pergamino, barras brillantes, rayos/estrellas de victoria y transición escénica. |
| `scripts/core/app_config.gd` (`AppConfig`) | Tema global `build_cozy_theme()`, tipografías Fredoka, áreas seguras Android y transición animada entre escenas. |
