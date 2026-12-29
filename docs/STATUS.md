# Cozy Sand — Estado del Proyecto (`STATUS.md`)

**Última actualización:** 2026-12-29  
**Repositorio oficial:** https://github.com/HikariLucy/Cozy-Sand  
**Rama principal (`main`):** Consolidada con **M0 + M1 + M2 + M3 + M3 Hotfix + M4 (`eb87509`)**  
**Hito activo (detenido para aprobación artística de Jesús y Camila, sin merge automático a `main`):** **M5 — Premium Pixel Art Prototype & Mobile UX Overhaul** (`feat/m5-visual-travel-experience`, PR #6, Pre-release **`v0.6.5-m5`**)

---

## 1. Estado actual en `feat/m5-visual-travel-experience` (`v0.6.5-m5`)

| Campo | Valor |
| :--- | :--- |
| **Hito actual** | **M5 — Premium Pixel Art Prototype & Mobile UX** (**100 % completado con correcciones de prueba real Android, en espera de decisión artística**) |
| **Versión Android / Tag** | **`0.6.5-m5` (`versionCode=12`)** — Pre-release `v0.6.5-m5` (APK `34,19 MB` + `SHA256SUMS.txt`) |
| **SHA256 APK (`cozy-sand-m5-premium-pixel-ux-debug.apk`)** | `7B8A6CC5E81D9FA372535EED3C2C1318A2D3E29854CDB9FB72E59D63D735F862` |
| **Motor verificado** | Godot `4.8.stable.official.6b1d9928d` (`gl_compatibility`, GDScript tipado estático) |
| **Suite headless (`tests/run_tests.gd`)** | **858 / 858 aserciones PASS (`0` fallos)** en **13 suites** (incluye `TestM5PremiumPixelAndUX`) |
| **Auditoría continua de colisiones** | **20 / 20 niveles WIN — `0` colisiones** |
| **Premium Pixel Art (PixelLab MCP)** | 24 sprites direccionales de vehículos (`SMALL_CAR`, `MINIBUS`, `LONG_BUS` × 8 dirs) + shader GPU de 6 colores calibrados (`vehicle_color_swap.gdshader`), Camila RPG (8 dirs + `idle`/`walk`/`celebrate`), tilesets Wang 32×32 de Playa y Bosque, utilería artesanal y muelle vertical *drive-through* de 5 bahías abiertas (corrigiendo el ingreso lateral). Selector **Estilo Visual del Escenario** movido al tope de Ajustes |
| **Rendimiento real escritorio (VSync OFF, Vega 10)** | **Premium Pixel Art:** **175,4 FPS** (`5,70 ms`) en Alta `2×2` (31k granos) • **85,7 FPS** (`11,67 ms`) en Ultra `3×3` (71k granos) • **59,8 FPS** en Estándar. **Simulación CPU optimizada 2,26×–3,56×** con paridad bit-a-bit verificada |
| **Mobile UX & Immersive Travel Map** | Scroll vertical táctil Android sin dependencia de `gui_get_hovered_control()` (`CozyTouchScroll`), Mapa de Viaje con cabecera sin solapar Nivel 1, terreno Wang de PixelLab, senderos curvos orgánicos S-curve, estrellas sin solapar carteles, HUD táctil ampliado (`62 px`) con **tira fija siempre visible de 5 bahías + colores + porcentajes**, Diario a pantalla completa y **Postal #2** corregida |
| **Pureza de la app para Camila** | **Cero botones Dev / Editor / Playground** en Menú o Ajustes; herramientas internas M4 y archivos crudos excluidos de la APK vía `exclude_filter`; cero tokens en repo o APK |
| **Validación física Android (`0.6.5-m5`)** | **Pendiente de nueva prueba física** tras corregir los 6 hallazgos reportados en las capturas reales del Xiaomi (`adb devices -l` no detectó teléfono conectado; actualización compatible `adb install -r`) |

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
  - **`v0.6.5-m5`** (`versionCode=12` — Correcciones de prueba real Xiaomi: Mapa con terreno Wang y curvas S-curve sin solapar Nivel 1, tira fija de 5 bahías con %, scroll táctil Android sin hover y selector Pixel Art al tope de Ajustes)

---

## 3. Bloqueos y próximos pasos

- **Bloqueos actuales:** Ninguno técnico; detenido explícitamente a la espera de la aprobación artística y prueba física en Android de Jesús y Camila para decidir si **Pixel Art Premium** se adopta como dirección artística definitiva o si se conserva **Miniatura 3D** antes de integrar PR #6 en `main` o iniciar **M6 — ASMR & Audio**.
