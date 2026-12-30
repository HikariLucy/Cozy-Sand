# Cozy Sand — Informe de Iteración: Mobile Game UI & Artistic Identity (`v0.6.2-m5`)

**Fecha:** 2026-12-29  
**Rama:** `feat/m5-visual-travel-experience` (PR #6 en borrador, sobre base `v0.6.1-m5` commit `fc7cb96`)  
**Motor:** Godot `4.8.stable.official.6b1d9928d` (`gl_compatibility`, GDScript con tipado estático)  
**Versión Android:** `0.6.2-m5` (`versionCode=9`, `com.hikarilucy.cozysand`, 100 % offline, sin herramientas Dev)

---

## 1. Resumen Ejecutivo

Esta iteración transforma integralmente la identidad visual y la interfaz de **Cozy Sand** bajo la nueva dirección artística ***Cozy Sand Craft*** (`docs/ART-DIRECTION.md` v2.0), abandonando por completo la estética de aplicación web/dashboard tematizada de iteraciones previas para adquirir el volumen, la calidez artesanal, la profundidad y la respuesta táctil de un videojuego casual móvil comercial:

- **Biblioteca reutilizable de componentes Godot (`scripts/ui/`):**
  - `CozyIcons` (`scripts/ui/cozy_icons.gd`): **17 íconos vectoriales SDF originales** rasterizados con anti-aliasing (`64×64`, contornos cálidos, brillo superior y caché en memoria), eliminando símbolos genéricos y emojis Unicode con riesgo de renderizado inconsistente en Android.
  - `CozyUIAnimator` (`scripts/ui/cozy_ui_animator.gd`): sistema de *game feel* UI no bloqueante (*squash & stretch* al pulsar botones, rebote elástico `TRANS_BACK`, respiración sutil del botón principal y del nodo de nivel activo, transiciones elásticas de apertura/cierre de modales y feedback háptico opcional).
  - `CozyCraftWidgets` (`scripts/ui/cozy_craft_widgets.gd`): fábrica de botones *candy-glaze* con brillo especular curvo superior y bisel 3D inferior, medallones circulares de ícono, cintas dobladas con remaches dorados, marcos de madera miel con pergamino cosido, barras de progreso brillantes, marco de arena con tachuelas de latón y lienzo animado de celebración de victoria (12 rayos dorados rotatorios + 42 partículas de confeti de arena).
  - Transición de escenas mejorada en `AppConfig.transition_to_scene()` con cortina tibia de arena y medallón flotante de cereza (`~320 ms`, segura en headless).
- **Menú Principal inmersivo a pantalla completa (`scripts/core/main_menu.gd`):** ilustración de Camila a sangre completa (*Playa de las Cerezas* o *Bosque de las Luciérnagas* según progreso), cielo animado con destellos/luciérnagas, carretera de arena inferior con **3 vehículos miniatura circulando en vivo**, logotipo flotante `COZY SAND` con 6 perlas de colores de arena y cinta de capítulo, cápsulas flotantes de Estrellas y Postales, botón circular de Ajustes, botón principal brillante con pulso de respiración y medallones táctiles **Destinos** y **Diario** en la zona del pulgar (cero tarjetas blancas genéricas ni barras inferiores web).
- **HUD de partida y pantallas secundarias rediseñadas (`scripts/gameplay/game_level.gd` + `scripts/core/main_menu.gd`):**
  - HUD con placa tallada en madera y crema, **5 indicadores circulares de bahía**, barra de progreso brillante, marco de madera con remaches dorados para la arena y medallones circulares de **Pausa**, **Reiniciar** y **Ajustes**.
  - **Mapa de Destinos** con placas ilustradas tipo postal, mini-paletas de paisaje y barras de progreso por capítulo.
  - **Selección de Niveles** transformada en un **camino serpentino de piedras numeradas** con estrellas doradas en niveles completados, nodo activo con pulso, candados en niveles bloqueados, sellos de postal en niveles 5 y 10 y etiquetas limpias sin solapamientos.
  - **Nuevo modal dedicado de Pausa** (`open_pause()` / `close_pause()`), **nuevo diálogo seguro de Confirmación de Reinicio** (`open_reset_confirm_modal()`), **Victoria celebratoria** con rayos solares, confeti y 3 estrellas secuenciales, **Derrota** y **Ajustes** artesanales (conservando intacto el selector **Estándar `1×` / Alta `2×2` / Ultra `3×3`**, el dash `4×–6×` y **cero controles Dev**).

---

## 2. Auditoría Visual de `v0.6.1-m5` (Por qué parecía una app web)

Antes de modificar el código se auditaron todas las pantallas reales de `v0.6.0-m5` / `v0.6.1-m5`, identificando 7 patrones de «app web tematizada» que se erradicaron en `v0.6.2-m5`:

| Patrón detectado en `v0.6.1-m5` | Solución artesanal implementada en `v0.6.2-m5` |
| :--- | :--- |
| Menú principal encerrado en una tarjeta vertical rectangular con pie de página tipo dashboard | Escena a pantalla completa con Camila + diorama vivo con autos miniatura y controles flotantes esculpidos |
| Botones planos con bordes uniformes sin volumen ni reflejo especular | Botones *candy-glaze* (`CozyCraftWidgets.style_candy_button`) con bisel 3D inferior, brillo curvo superior y *squash & stretch* |
| Cabeceras de modales con texto plano + botón `X` cuadrado | Cintas dobladas sobresalientes con remaches dorados + botón circular coral `X` en la esquina superior derecha |
| Selección de niveles en cuadrícula uniforme tipo tabla (`2×5` tarjetas) | Camino serpentino de piedras numeradas (*Stepping-Stone Journey Path*) con sendero punteado, estrellas y sellos de postal |
| Uso de glifos Unicode / emojis (`⚙`, `↺`, `⏳`, `★`) inconsistentes entre fuentes y teléfonos | 17 íconos vectoriales SDF propios (`CozyIcons`) y texto tipográfico limpio con `Fredoka` emboldened |
| Sin pantalla de Pausa dedicada ni confirmación visual al reiniciar progreso | Modal dedicado de Pausa en partida + diálogo seguro `¿Reiniciar Viaje?` |
| Victoria estática sin arco celebratorio | Rayos dorados giratorios, 42 partículas de confeti de arena y 3 estrellas doradas con rebote escalonado |

---

## 3. Comparativas Visuales Reales (Antes `v0.6.0/v0.6.1-m5` vs. Después `v0.6.2-m5`)

Todas las capturas fueron generadas con el motor real (`Godot 4.8-stable`, `gl_compatibility`) y verificadas visualmente una por una tras dos pasadas de pulido (ajuste de grosor tipográfico Fredoka, espaciado `116 px` del camino de niveles, encuadre de costuras del pergamino e indicadores circulares de bahía).

### 3.1 Menú Principal (Playa y Bosque)

| Pantalla | Antes (`v0.6.0-m5`) | Después (`v0.6.2-m5` — *Cozy Sand Craft*) |
| :--- | :---: | :---: |
| **Menú — Playa de las Cerezas** | ![Menú Playa Antes](evidence/m5/after_01_menu_beach.png) | ![Menú Playa Después](evidence/m5_ui/01_menu_beach_immersive.png) |
| **Menú — Bosque de las Luciérnagas** | ![Menú Bosque Antes](evidence/m5/after_02_menu_forest.png) | ![Menú Bosque Después](evidence/m5_ui/02_menu_forest_immersive.png) |

### 3.2 Mapa de Destinos, Camino de Niveles y Diario de Camila

| Pantalla | Antes (`v0.6.0-m5`) | Después (`v0.6.2-m5` — *Cozy Sand Craft*) |
| :--- | :---: | :---: |
| **Mapa de 10 Destinos** | ![Destinos Antes](evidence/m5/after_03_destinations_10.png) | ![Destinos Después](evidence/m5_ui/03_destinations_postcards.png) |
| **Selección de Niveles (Camino Serpentino)** | ![Niveles Antes](evidence/m5/after_04_levels_beach.png) | ![Niveles Después](evidence/m5_ui/04_levels_journey_path.png) |
| **Diario de Camila (Postales)** | *(Formato tarjeta simple)* | ![Diario Después](evidence/m5_ui/12_diary_crafted.png) |

### 3.3 HUD de Partida (Playa y Bosque con Arena `Alta 2×2`)

| Pantalla | Antes (`v0.6.1-m5`) | Después (`v0.6.2-m5` — *Cozy Sand Craft*) |
| :--- | :---: | :---: |
| **Partida Playa L01 (HUD esculpido)** | ![Playa HUD Antes](evidence/m5_feel/02_l01_density_high_2x2.png) | ![Playa HUD Después](evidence/m5_ui/05_gameplay_beach_hud.png) |
| **Partida Bosque L11 (Arena cayendo `2×2`)** | ![Bosque HUD Antes](evidence/m5_feel/04_l11_bosque_high_2x2_pouring.png) | ![Bosque HUD Después](evidence/m5_ui/06_gameplay_forest_hud.png) |

### 3.4 Pantallas Secundarias: Pausa, Victoria, Derrota, Ajustes y Confirmación

| Pausa (Nuevo) | Victoria Celebratoria | Derrota |
| :---: | :---: | :---: |
| ![Pausa](evidence/m5_ui/07_pause_modal.png) | ![Victoria](evidence/m5_ui/08_victory_celebration.png) | ![Derrota](evidence/m5_ui/09_defeat_modal.png) |

| Ajustes Artesanales (con Densidad `1× / 2×2 / 3×3`, sin Dev) | Confirmación de Reinicio (Nuevo) |
| :---: | :---: |
| ![Ajustes](evidence/m5_ui/10_settings_crafted.png) | ![Confirmación](evidence/m5_ui/11_confirm_reset_modal.png) |

### 3.5 Adaptación Responsive `20:9` (Relación Xiaomi `1220×2712`, capturada a `324×720`)

| Menú `20:9` | Partida `20:9` |
| :---: | :---: |
| ![Menú 20:9](evidence/m5_ui/13_xiaomi_20x9_menu.png) | ![Partida 20:9](evidence/m5_ui/14_xiaomi_20x9_gameplay.png) |

---

## 4. Video Real de Navegación y Jugabilidad

- **Archivo:** [`docs/reports/evidence/m5_ui/m5_ui_navigation_gameplay.avi`](evidence/m5_ui/m5_ui_navigation_gameplay.avi)
- **Script reproducible:** `tools/record_m5_ui_video.gd`
- **Especificaciones reales:** `450×800`, `18 FPS`, **`373` fotogramas (`20,7 s`)** grabados con `Godot --write-movie` (renderizado OpenGL 3.3 Compatibility real).
- **Recorrido mostrado:** Menú principal con autos miniatura circulando → apertura elástica de *Mapa de Destinos* → *Camino de Niveles* → entrada a Nivel 1 (*Fresa de Verano*, `Alta 2×2`) → dash rápido con estelas y polvo + cascada granular fina → modal de Pausa → pantalla celebratoria de Victoria con rayos solares, confeti y 3 estrellas.

---

## 5. Pruebas Automatizadas y Auditoría de Tráfico

Ejecutadas tras finalizar el rediseño UI en modo headless (`Godot 4.8-stable`):

- **Suite completa (`tests/run_tests.gd`):** **`674 / 674` aserciones PASS (`0` fallos)** en **11 suites**:
  - `TestProjectBoot` (`17`), `TestSandSimulation` (`28`), `TestSandM1Engine` (`50`), `TestSandCollectors` (`41`), `TestVehicleBlocker` (`15`), `TestM2Puzzle` (`156`), `TestM3Refinement` (`111`), `TestM4Intelligence` (`67`), `TestM5VisualExperience` (`74`), `TestM5GameFeelDensity` (`36`) y la nueva suite **`TestM5MobileUICraft` (`79`)**.
- **Auditoría continua de colisiones (`tools/audit_traffic_collisions.gd`):** **`20 / 20` niveles WIN** (`8.524` ticks auditados, **`0` colisiones**, `STATUS: PASS`).

---

## 6. Medición Real de Rendimiento (Escritorio Windows — No extrapolado a Android)

> **Entorno de medición exacto:** Windows 11 x64 • GPU integrada **AMD Radeon(TM) RX Vega 10 Graphics** • OpenGL 3.3 Compatibility (`gl_compatibility`) • Ventana `450×800` • Script `tools/benchmark_m5_ui_perf.gd`.  
> **Nota de honestidad técnica:** Estas cifras corresponden exclusivamente a escritorio integrado (Vega 10) y **no** representan ni sustituyen mediciones físicas en teléfonos Android (como Adreno 810).

| Escenario medido (`benchmark_m5_ui_perf.gd`) | Promedio (`ms`) | P95 (`ms`) | Máximo (`ms`) | FPS est. |
| :--- | ---: | ---: | ---: | ---: |
| **Menú Principal (Diorama vivo en reposo, 90 frames)** | `16,66 ms` | `18,10 ms` | `18,78 ms` | `~60,0 FPS` |
| **Transiciones UI (4 modales + pop-in/out elástico)** | `17,68 ms` | `19,24 ms` | `66,14 ms` | `~56,6 FPS` |
| **Partida L11 `Alta 2×2` (`192×192`, `31.492` granos) — Tick Simulación** | `11,47 ms` | `21,30 ms` | `24,75 ms` | `~87,2 Hz` |
| **Partida L11 `Alta 2×2` (`192×192`, `31.492` granos) — Fotograma completo** | `47,89 ms` | `81,15 ms` | `84,19 ms` | `~20,9 FPS` |
| **Partida L11 `Ultra 3×3` (`288×288`, `70.857` granos) — Tick Simulación** | `21,30 ms` | `37,83 ms` | `47,50 ms` | `~47,0 Hz` |
| **Partida L11 `Ultra 3×3` (`288×288`, `70.857` granos) — Fotograma completo** | `61,21 ms` | `84,49 ms` | `100,18 ms` | `~16,3 FPS` |
| **Overlay Victoria (Rayos 30 Hz + 42 confeti + pausa auto de sim)** | `50,12 ms` | `67,77 ms` | `83,28 ms` | `~20,0 FPS` |

*Observaciones técnicas:*
1. El nuevo Menú Principal con diorama vivo y las transiciones elásticas de los 4 modales corren a **~57–60 FPS** estables (`16,66–17,68 ms`) sin sobrecarga apreciable.
2. En el overlay de Victoria, pausar automáticamente la simulación en segundo plano y limitar el redibujado de rayos/confeti a 30 Hz redujo el tiempo medio de fotograma en un **30,5 %** (de `72,15 ms` a `50,12 ms` sobre la escena 3D activa).
3. Durante partida activa con `Alta 2×2`, la lógica de simulación mantiene `11,47 ms` promedio (comparable al baseline de `v0.6.1-m5`), mientras el tiempo de fotograma completo refleja la carga de sombreado 3D + shader granular sobre la iGPU Radeon Vega 10 de escritorio; se mantiene **`Alta 2×2`** como perfil por defecto y **`Estándar 1×`** / **`Ultra 3×3`** seleccionables por la jugadora en Ajustes.

---

## 7. Procedencia de Recursos y Pureza del Producto

- **Íconos UI (17 íconos `64×64`):** 100 % originales generados procedimentalmente mediante SDF en `scripts/ui/cozy_icons.gd` (licencia propia del proyecto, cero dependencias externas).
- **Decoraciones, cintas, marcos, pergaminos, autos del diorama y confeti:** 100 % código vectorial original en GDScript (`scripts/ui/cozy_craft_widgets.gd`, `scripts/core/main_menu.gd`).
- **Tipografía:** `Fredoka-Variable.ttf` bajo licencia **SIL Open Font License 1.1** (`assets/fonts/OFL-Fredoka.txt`), con ajuste `variation_embolden` para máxima nitidez móvil.
- **Ilustraciones de Camila:** recursos originales ya versionados del proyecto (`assets/textures/camila/`).
- **Pureza para Camila:** Cero publicidad, cero monedas, cero energía, cero micropagos, cero vidas limitadas, cero botones Dev/Editor/Playground en la app, `permissions/internet=false` y herramientas internas excluidas vía `exclude_filter`.

---

## 8. Compilación Android (`0.6.2-m5`) y Limitaciones Conocidas

- **APK generada (no versionada en Git):** `build/android/cozy-sand-m5-ui-debug.apk`
- **Package ID:** `com.hikarilucy.cozysand` (misma firma debug -> actualización directa con `adb install -r` conservando progreso, postales y ajustes de `SaveManager` v2)
- **Versión:** `0.6.2-m5` (`versionCode=9`, `arm64-v8a`, `gl_compatibility`, `permissions/internet=false`)
- **Tamaño:** `33,92 MB` (`35.563.638` bytes; solo `+37 KB` sobre `v0.6.1-m5` gracias a la arquitectura procedimental sin atlas pesados)
- **SHA256:** `3D3452F774ED1C4EAFBB352B1A1BB3052E982E24AAA657B626DC630A3CF104E8`
- **Validación física Android:** **Pendiente** (`adb devices -l` no detectó ningún teléfono conectado durante la compilación).
- **Limitaciones conocidas:**
  1. Falta validar en el teléfono Xiaomi real la sensación táctil de los nuevos botones, las transiciones y el rendimiento real de `Alta 2×2` / `Ultra 3×3` con el nuevo HUD.
  2. La música relajante ambiental y el banco ASMR dedicado siguen planificados para **M6** (el deslizador de música en Ajustes indica honestamente *(próximamente en M6)*).
  3. Los destinos `3–10` (niveles `21–100`) continúan honestamente marcados como *Próximamente* hasta M7.
