# Informe Técnico y Artístico — M5: Premium Pixel Art Prototype & Mobile UX Overhaul (`v0.6.4-m5`)

**Fecha:** 2026-12-29  
**Rama activa:** `feat/m5-visual-travel-experience`  
**Versión Android:** `0.6.4-m5` (`versionCode = 11`, Package ID `com.hikarilucy.cozysand`)  
**Motor:** Godot `4.8-stable` (`gl_compatibility`, GDScript con tipado estático, 100% offline)

---

## 1. Resumen Ejecutivo

Esta iteración entrega **dos bloques completos y verificados**, respetando la pausa obligatoria antes de extender el estilo Pixel Art a los 20 niveles y sin realizar merge automático a `main`:

1. **Premium Pixel Art: Final Artistic Prototype** — Reemplazo total del prototipo procedural rechazado (`v0.6.3-m5`) por recursos PNG originales artesanales con transparencia generados mediante el servidor MCP oficial de **PixelLab** (20/20 generaciones controladas dentro de la cuota diaria gratuita, 0 créditos desperdiciados, 0 tokens versionados en el repositorio ni en la APK).
   - **3 clases de vehículos × 8 orientaciones pixel art reales (24 PNGs)** con compartimento de carga de madera visible y shader GPU selectivo por tono (`vehicle_color_swap.gdshader`) calibrado a los 6 colores de `SandColorPalette`.
   - **2 escenarios jugables de demostración** con autotiling Wang de 16 tiles (`beach_ocean_sand`, `beach_sand_road`, `forest_moss_path`), muelle/estación de 5 bahías **drive-through abiertas de Sur a Norte** con pilares divisores entre carriles y faroles de latón (corrigiendo el ingreso lateral irrealista reportado en pruebas), y utilería artesanal de bioma.
   - **Camila en pixel art RPG** (8 direcciones + animaciones de 4 fotogramas `idle`, `walk` y `celebrate`) integrada en el Mapa de Viaje, conservando intactas las postales ilustradas de alta resolución.
   - **Corrección anatómica de la Postal #2 («Hasta pronto, playa»):** regenerada en postura frontal natural saludando con la mano derecha y sosteniendo su canasta de mimbre con la izquierda.
   - **Optimización de rendimiento (CPU + GPU):** bucle interno optimizado en `SandSimulation._step_gravity_chunked()` (paridad bit-a-bit verificada), desactivación real del `SubViewport` 3D (`UPDATE_DISABLED`) en modo Pixel Art, horneado estático de terreno Wang en un único `Sprite2D` por nivel, y caché de gradiente en `_DestinationBackdrop`.

2. **Mobile UX & Immersive Travel Map** — Transformación completa de la navegación móvil y legibilidad táctil:
   - **Corrección crítica del desplazamiento vertical táctil (`CozyTouchScroll`):** controlador reutilizable con arrastre táctil real (`InputEventScreenTouch` / `InputEventScreenDrag`), inercia exponencial, propagación automática de `MOUSE_FILTER_PASS` en contenedores interiores y supresión de toques accidentales sobre botones al deslizar.
   - **Mapa de Viaje inmersivo a pantalla completa (`TravelMapOverlay`):** reemplaza la ventana modal anterior por un mapa continuo vertical de borde a borde con senderos curvos orgánicos, nodos táctiles de `76–82 px`, números legibles (`28–32 px`), postales coleccionables visibles en hitos, Camila animada caminando/celebrando y horizontes integrados para destinos futuros 3–10.
   - **Diario de Viaje a pantalla completa (`TravelDiaryView`):** álbum cómodo a pantalla completa con postales grandes de alta resolución sin pixelar, visor ampliado sin temporizador, separadores visuales por destino y sobres sellados para recuerdos pendientes.
   - **HUD de partida rediseñado:** botones táctiles de `58 px` (`>= 48 dp`), título de `20 px`, barra de progreso expresiva de `18 px` con porcentaje visible, y chips de bahía ampliados (`84×38 px`).
   - **Flujo de progresión continuo:** `Mapa → Nivel → Partida → Victoria → Postal (si aplica) → Mapa (Camila camina) → Siguiente Nivel`.

---

## 2. Procedencia de Recursos Artísticos (PixelLab MCP + Nano Banana)

Ningún recurso comercial de terceros fue utilizado. Todos los sprites pixel art originales fueron generados mediante el servidor MCP oficial de PixelLab (`https://api.pixellab.ai/mcp`) y limpiados con `tools/process_pixelart_assets.gd`:

| Recurso | Herramienta PixelLab / Generador | ID de Referencia / Job | Tamaño | Costo |
| :--- | :--- | :--- | :--- | :--- |
| Camila RPG (8 direcciones) | `create_character` (`v3`) | `61769080-9372-4125-92bf-27717e69957f` | `64×64` (×8) | 2 gens |
| Camila `idle`, `walk`, `celebrate` (4f c/u) | `animate_character` (`pixminimax`) | `61769080-9372-4125-92bf-27717e69957f` | `84×84` (×12) | 3 gens |
| Auto pequeño (`small_car`) maestro + 8 dirs | `create_image_pixen` + `create_object_pro_flash` | `f8ac5ff5...` / `5339eee7...` | `64×64` (×8) | 2 gens |
| Minibús (`minibus`) maestro + 8 dirs | `create_image_pixen` + `create_object_pro_flash` | `2dd308ca...` / `943465b6...` | `72×72` (×8) | 2 gens |
| Bus largo (`long_bus`) maestro + 8 dirs | `create_image_pixen` + `create_object_pro_flash` | `c4d86c7f...` / `rot8_long_bus` | `84×84` (×8) | 2 gens |
| Tileset Wang Playa (Océano → Arena) | `create_topdown_tileset` (`standard`) | `8d1da58d-4a6c-4b69-b947-0054633ab3f0` | `128×128` (16 tiles 32px) | 1 gen |
| Tileset Wang Playa (Arena → Adoquín Costero) | `create_topdown_tileset` (encadenado) | `beach_sand_road` | `128×128` (16 tiles 32px) | 1 gen |
| Tileset Wang Bosque (Suelo → Sendero Musgo) | `create_topdown_tileset` (`standard`) | `d7856818-0f70-4432-b052-4e66d0636376` | `128×128` (16 tiles 32px) | 1 gen |
| Palmera tropical + sombrilla/castillo/cangrejo | `create_image_pixen` | `944a3d10...` / `4302ab2c...` | `64×80` / `144×56` | 2 gens |
| Árbol nocturno + farol/hongos/roca musgosa | `create_image_pixen` | `b7d93a45...` / `ecf9aab8...` | `72×88` / `144×56` | 2 gens |
| Muelle de madera con faroles de latón (textura bahías) | `create_image_pixen` | `a7880b94-31e4-4fc7-a29a-8efe0f79bf45` | `160×56` | 1 gen |
| Postal #2 («Hasta pronto, playa» corregida) | `image-generator` (Nano Banana) | `cozy_sand_postcard_2_farewell_beach` | `1376×768` | N/A |

*(Total PixelLab consumido: 20/20 generaciones de cuota diaria gratuita, incluyendo 1 muestra exploratoria inicial `08b055bd...`.)*

---

## 3. Benchmarks de Rendimiento (Antes vs Después — Hardware Etiquetado)

**Entorno de medición:** Windows 11 Desktop (8 hilos CPU), GPU **AMD Radeon(TM) RX Vega 10 Graphics** (OpenGL 3.3 Compatibility), Godot `4.8-stable`. **No se extrapola directamente a Android**; queda pendiente medición física en Xiaomi Android 16 cuando el dispositivo esté conectado.

### 3.1 Perfilado Separado de Simulación CPU (`tools/benchmark_pixel_perf.gd`)

| Densidad | Nivel | Granos | `sim` Antes (`v0.6.3`) | `sim` Después (`v0.6.4`) | Mejora CPU Sim | `traffic` | `tex_sync` |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| Estándar (`96×96`) | L01 | 7.861 | 12.75 ms | **3.58 ms** | **3.56×** | 0.15 ms | 0.03 ms |
| Alta (`192×192`) | L01 | 31.444 | 22.98 ms | **10.16 ms** | **2.26×** | 0.05 ms | 0.02 ms |
| Alta (`192×192`) | L13 | 31.362 | 25.13 ms | **11.02 ms** | **2.28×** | 0.04 ms | 0.02 ms |
| Alta (`192×192`) | L20 | 31.284 | 17.29 ms | **8.55 ms** | **2.02×** | 0.06 ms | 0.02 ms |
| Ultra (`288×288`) | L01 | 70.749 | 55.19 ms | **17.56 ms** | **3.14×** | 0.03 ms | 0.02 ms |

### 3.2 Benchmark Vivo GPU + CPU sin Contención (`tools/benchmark_live_fps.gd`, VSync OFF, Nivel 1 con 3 vehículos activos)

| Estilo Visual | Densidad | Tiempo/Frame | FPS Reales (Escritorio) | `sim` | `tex_sync` | Render/UI |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: |
| **Premium Pixel Art** | Estándar (`1×1`) | 16.73 ms | **59.8 FPS** | 2.88 ms | 0.07 ms | 13.78 ms |
| **Premium Pixel Art** | **Alta (`2×2`, default)** | **5.70 ms** | **175.4 FPS** | 0.67 ms | 0.04 ms | 5.00 ms |
| **Premium Pixel Art** | Ultra (`3×3`) | 11.67 ms | **85.7 FPS** | 2.74 ms | 0.05 ms | 8.88 ms |
| Miniatura 3D | Estándar (`1×1`) | 25.60 ms | 39.1 FPS | 4.59 ms | 0.08 ms | 20.93 ms |
| Miniatura 3D | Alta (`2×2`) | 33.08 ms | 30.2 FPS | 7.37 ms | 0.09 ms | 25.62 ms |
| Miniatura 3D | Ultra (`3×3`) | 36.20 ms | 27.6 FPS | 10.94 ms | 0.09 ms | 25.17 ms |

> Ninguna densidad de arena fue reducida: se conservan exactamente los `31.444` granos en Alta (`2×2`) y `70.749` granos en Ultra (`3×3`), junto con todas las correcciones de Fase A (cero rayas horizontales, cero audio granular infinito, transferencia completa antes de victoria).

---

## 4. Evidencias Visuales y Estado de Validación Android

- Hoja de sprites de vehículos (3 clases × 8 direcciones + 6 colores GPU): `docs/evidence/m5_pixel_vehicles_sheet.png`
- Hoja de animaciones de Camila (8 direcciones + `idle`/`walk`/`celebrate`): `docs/evidence/m5_pixel_camila_sheet.png`
- Escenario Playa de las Cerezas L1 (muelle abierto vertical drive-through + recolección activa): `docs/evidence/m5_premium_pixel_beach_l01.png`, `docs/evidence/m5_premium_pixel_beach_l01_active.png`
- Escenario Bosque de las Luciérnagas L13 & L20: `docs/evidence/m5_premium_pixel_forest_l13.png`, `docs/evidence/m5_premium_pixel_forest_l20.png`
- Comparativa directa Premium Pixel Art vs Miniatura 3D: `docs/evidence/m5_pixel_comparison_collage.png`, `docs/evidence/m5_pixel_forest_comparison.png`
- Mapa de Viaje a pantalla completa (Playa, Bosque, Horizontes Futuros, aspecto 20:9 `1220×2712`): `docs/evidence/m5_mobile_ux_map_beach.png`, `docs/evidence/m5_mobile_ux_map_forest.png`, `docs/evidence/m5_mobile_ux_map_horizons.png`, `docs/evidence/m5_mobile_ux_map_20_9.png`
- Diario de Viaje a pantalla completa (incluyendo Postal #2 corregida y scroll vertical): `docs/evidence/m5_mobile_ux_diary_top.png`, `docs/evidence/m5_mobile_ux_diary_scrolled.png`
- Video real de jugabilidad y desplazamiento vertical: `docs/evidence/m5_premium_pixel_and_ux_demo.avi`

**Estado físico Android:** Al ejecutar `adb devices -l` no había ningún dispositivo Android conectado por USB; la APK `0.6.4-m5` (`versionCode=11`) se publica como **Pre-release** pendiente de validación física en el Xiaomi Android 16 por parte de Jesús y Camila para decisión artística definitiva (**Premium Pixel Art** vs **Miniatura 3D**).
