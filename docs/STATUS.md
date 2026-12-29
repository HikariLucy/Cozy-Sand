# Cozy Sand — Estado del Proyecto (`STATUS.md`)

**Última actualización:** 2026-12-29  
**Repositorio oficial:** https://github.com/HikariLucy/Cozy-Sand  
**Rama principal (`main`):** Consolidada con **M0 + M1 + M2 + M3 + M3 Hotfix + M4 (`eb87509`)**  
**Hito activo (detenido para aprobación artística de Jesús y Camila, sin merge automático a `main`):** **M5 — Premium Pixel Art Prototype & Mobile UX Overhaul** (`feat/m5-visual-travel-experience`, PR #6, Pre-release **`v0.6.4-m5`**)

---

## 1. Estado actual en `feat/m5-visual-travel-experience` (`v0.6.4-m5`)

| Campo | Valor |
| :--- | :--- |
| **Hito actual** | **M5 — Premium Pixel Art Prototype & Mobile UX** (**100 % completado, en espera de decisión artística**) |
| **Versión Android / Tag** | **`0.6.4-m5` (`versionCode=11`)** — Pre-release `v0.6.4-m5` (APK `34,18 MB` + `SHA256SUMS.txt`) |
| **SHA256 APK (`cozy-sand-m5-premium-pixel-ux-debug.apk`)** | `B3B7CC1222802BD3864F59EEF4E0F8728313A3AEDAD78617DB7EF64AB6B24E64` |
| **Motor verificado** | Godot `4.8.stable.official.6b1d9928d` (`gl_compatibility`, GDScript tipado estático) |
| **Suite headless (`tests/run_tests.gd`)** | **858 / 858 aserciones PASS (`0` fallos)** en **13 suites** (incluye `TestM5PremiumPixelAndUX`) |
| **Auditoría continua de colisiones** | **20 / 20 niveles WIN — `0` colisiones** |
| **Premium Pixel Art (PixelLab MCP)** | 24 sprites direccionales de vehículos (`SMALL_CAR`, `MINIBUS`, `LONG_BUS` × 8 dirs) + shader GPU de 6 colores calibrados (`vehicle_color_swap.gdshader`), Camila RPG (8 dirs + `idle`/`walk`/`celebrate`), tilesets Wang 32×32 de Playa y Bosque, utilería artesanal y muelle vertical *drive-through* de 5 bahías abiertas (corrigiendo el ingreso lateral) |
| **Rendimiento real escritorio (VSync OFF, Vega 10)** | **Premium Pixel Art:** **175,4 FPS** (`5,70 ms`) en Alta `2×2` (31k granos) • **85,7 FPS** (`11,67 ms`) en Ultra `3×3` (71k granos) • **59,8 FPS** en Estándar. **Simulación CPU optimizada 2,26×–3,56×** con paridad bit-a-bit verificada |
| **Mobile UX & Immersive Travel Map** | Scroll vertical táctil con arrastre e inercia (`CozyTouchScroll`), Mapa de Viaje y Diario a pantalla completa (`720×1280` y `1220×2712`), HUD táctil ampliado (`58 px` / `>= 48 dp`), flujo continuo `Mapa → Partida → Victoria → Postal → Mapa`, y **Postal #2 («Hasta pronto, playa»)** regenerada con anatomía frontal corregida |
| **Pureza de la app para Camila** | **Cero botones Dev / Editor / Playground** en Menú o Ajustes; herramientas internas M4 y archivos crudos excluidos de la APK vía `exclude_filter`; cero tokens en repo o APK |
| **Validación física Android (`0.6.4-m5`)** | **Pendiente** (`adb devices -l` no detectó ningún teléfono conectado durante la compilación; actualización compatible `adb install -r` conservando el guardado local) |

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
  - **`v0.6.4-m5`** (`versionCode=11` — M5 Premium Pixel Art Prototype, 175 FPS Optimization & Mobile UX Overhaul)

---

## 3. Bloqueos y próximos pasos

- **Bloqueos actuales:** Ninguno técnico; detenido explícitamente a la espera de la aprobación artística y prueba física en Android de Jesús y Camila para decidir si **Pixel Art Premium** se adopta como dirección artística definitiva o si se conserva **Miniatura 3D** antes de integrar PR #6 en `main` o iniciar **M6 — ASMR & Audio**.
