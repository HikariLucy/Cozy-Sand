# Cozy Sand — Estado del Proyecto (`STATUS.md`)

**Última actualización:** 2026-12-29  
**Repositorio oficial:** https://github.com/HikariLucy/Cozy-Sand  
**Rama principal (`main`):** Consolidada con **M0 + M1 + M2 + M3 + M3 Hotfix + M4 (`eb87509`)**  
**Hito activo (sin merge automático a `main`):** **M5 — World Expansion, Visual Cohesion & ASMR Polish (Hotfix Derrota & Flujo Mapa)** (`feat/m5-visual-travel-experience`, PR #6, Pre-release **`v0.7.2-m5`**)

---

## 1. Estado actual en `feat/m5-visual-travel-experience` (`v0.7.2-m5`)

| Campo | Valor |
| :--- | :--- |
| **Hito actual** | **M5 — World Expansion (50 niveles, 5 destinos, 10 postales) + Hotfix Pantalla de Derrota & Victoria → Mapa** (**100 % completado**) |
| **Versión Android / Tag** | **`0.7.2-m5` (`versionCode=15`)** — Pre-release `v0.7.2-m5` (APK `40,95 MB` + `SHA256SUMS.txt`) |
| **SHA256 APK (`cozy-sand-m5-v0.7.2-debug.apk`)** | `47AD040C7B4FC3E2B9BE559529E325840FD022EF86F9F2515BACEBAB4A1D1AFF` |
| **Motor verificado** | Godot `4.8.stable.official.6b1d9928d` (`gl_compatibility`, GDScript tipado estático) |
| **Suite headless (`tests/run_tests.gd`)** | **1.134 / 1.134 aserciones PASS (`0` fallos)** en **14 suites** (incluye regresión de derrota con piso sellado Alta `2×2` y transición automática Victoria → Mapa) |
| **Auditoría continua de colisiones** | **50 / 50 niveles WIN — `22.890` ticks — `0` colisiones (`PASS`)** |
| **Hotfix Derrota y Flujo Mapa (`v0.7.2-m5`)** | Corrección de bloqueo silencioso de la pantalla de derrota en densidades Alta/Ultra (micro-avalanchas superiores mantenían `active_particles > 0` 25–40 s tras sellar la fila de extracción): `SandSimulation.is_extraction_floor_sealed()` + respaldo de inactividad (`160` ticks) disparan la pantalla de derrota en ~0,8 s. Al superar cualquier nivel ahora siempre pasa al **Mapa del Viaje** (tras la ceremonia de Postal si se desbloqueó una nueva) con Camila caminando al siguiente nivel. |
| **Aislamiento de capas modales (Fase A.1)** | Jerarquía estricta `CanvasLayer` (`0` Mundo/HUD → `10` FX tablero → `20` Modales → `30` Mapa/Diario → `40` Postales → `120` Transiciones) + `PixelPlayfieldView` con `y_sort_enabled=true` y `max_z=0` + bloqueo total de input sobre tablero |
| **Velocidad Dash afinada (Fase A.2)** | Reducción centralizada de **`-12,5 %`** (`DASH_VELOCITY_TUNING_FACTOR = 0.875`) conservando respuesta instantánea, estelas y `0` bloqueos |
| **Unificación Pixel Art Premium (5 Destinos)** | Nuevo `PixelBiomeAtlas` (0 créditos PixelLab usados): vistas superiores pixel art 16-bit + tilesets Wang y props para **Playa**, **Bosque**, **Jardín de Sakura (21–30)**, **Pueblo de los Dulces (31–40)** y **Alpes Nevados (41–50)**; **Miniatura 3D** conservada como alternativa en Ajustes |
| **Postales y Mapa de Viaje (Fases D–E)** | Mapa inmersivo de 5 regiones (1–50) + Horizontes (51–100) con banner de llegada por destino + **10 / 10 postales ilustradas de Camila** en alta resolución + desbloqueo automático de Nivel 21 para partidas previas `20/20` |
| **ASMR Granular & Ambiente (Fase F)** | Flujo granular suavizado con 3 texturas en ventana de Hann (2 voces con compresión logarítmica) + 5 paisajes sonoros procedurales por destino + chime de combo y destello final, protegidos por `AudioState` |
| **Rendimiento medido escritorio (Vega 10)** | Renderizado vivo N25 (3 vehículos activos): Alta `2×2` `avg=33,02 ms` (`P95=70,42 ms`, `sim=11,15 ms`, `sync=0,09 ms`) • Movie Maker 24 FPS: CPU `6,75 ms/f` · GPU `14,48 ms/f` |
| **Validación física Android (`0.7.2-m5`)** | **Pendiente** (`adb devices -l` no detectó teléfono conectado; APK instalable sobre `v0.7.1-m5` / `v0.7.0-m5` conservando progreso) |

---

## 2. Estado de ramas, PRs y Releases

- **`main`:** `eb87509c13da37ff5c16e2c9d9f20e31ac69ad0f` (PRs `#1`, `#2`, `#3`, `#4` y `#5` integrados preservando historial completo).
- **`feat/m5-visual-travel-experience`:** PR #6 en borrador (`--base main`).
- **GitHub Releases Android (pre-releases descargables, sin GitHub Actions):**
  - `v0.3.0-m2` (`versionCode=3`)
  - `v0.4.1-m3` (`versionCode=5` — M3 + Hotfix crítico de tráfico)
  - `v0.5.0-m4` (`versionCode=6` — M4 Level Intelligence + 20 niveles + 4 postales)
  - `v0.6.0-m5` (`versionCode=7` — M5 Visual Experience)
  - `v0.6.1-m5` (`versionCode=8` — M5 Game Feel & Sand Density)
  - `v0.6.2-m5` (`versionCode=9` — M5 Mobile Game UI & Artistic Identity)
  - `v0.6.3-m5` (`versionCode=10` — M5 Living Worlds & Travel Journey: Fase A–E)
  - `v0.6.4-m5` (`versionCode=11` — M5 Premium Pixel Art Prototype, 175 FPS Optimization & Mobile UX Overhaul)
  - `v0.6.5-m5` (`versionCode=12` — Correcciones de prueba real Xiaomi)
  - `v0.7.0-m5` (`versionCode=13` — World Expansion 50 niveles / 5 destinos / 10 postales, CanvasLayer modal isolation, -12,5 % dash, Pixel Art unificado y ASMR granular + ambiente)
  - `v0.7.1-m5` (`versionCode=14` — Hotfix crash Android en Etapa 21: corrección de buffer `AudioStreamWAV.loop_end`, `decompress()` seguro en imágenes Pixel Art, eliminación de doble `bind_session()` y horneado diferido del Mapa)
  - **`v0.7.2-m5`** (`versionCode=15` — Hotfix pantalla de Derrota en densidades Alta/Ultra mediante `is_extraction_floor_sealed()` + transición automática al Mapa del Viaje al superar cualquier nivel)

---

## 3. Bloqueos y próximos pasos

- **Bloqueos actuales:** Ninguno técnico; detenido explícitamente a la espera de la aprobación artística y prueba física en Android de Jesús y Camila para decidir si **Pixel Art Premium** se adopta como dirección artística definitiva o si se conserva **Miniatura 3D** antes de integrar PR #6 en `main` o iniciar **M6 — ASMR & Audio**.
