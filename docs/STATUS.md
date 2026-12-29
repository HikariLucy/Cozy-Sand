# Cozy Sand — Estado del Proyecto (`STATUS.md`)

**Última actualización:** 2026-12-29  
**Repositorio oficial:** https://github.com/HikariLucy/Cozy-Sand  
**Rama principal (`main`):** Consolidada con **M0 + M1 + M2 + M3 + M3 Hotfix + M4 (`eb87509`)**  
**Hito activo (listo para auditoría, sin merge automático a `main`):** **M5 — Visual Experience + Game Feel/Density + Mobile UI Identity + Living Worlds & Travel Journey** (`feat/m5-visual-travel-experience`, PR #6, Pre-release **`v0.6.3-m5`**)

---

## 1. Estado actual en `feat/m5-visual-travel-experience` (`v0.6.3-m5`)

| Campo | Valor |
| :--- | :--- |
| **Hito actual** | **M5 — Living Worlds & Travel Journey** (**100 % completado, detenido para auditoría y validación física**) |
| **Versión Android / Tag** | **`0.6.3-m5` (`versionCode=10`)** — Pre-release `v0.6.3-m5` (APK `33,98 MB` + `SHA256SUMS.txt`) |
| **SHA256 APK (`cozy-sand-m5-living-worlds-debug.apk`)** | `6148073562B750D6EFA9BE514F31115C328BB867B5A0086890E99B6AA19C3506` |
| **Motor verificado** | Godot `4.8.stable.official.6b1d9928d` (`gl_compatibility`, GDScript tipado estático) |
| **Suite headless (`tests/run_tests.gd`)** | **727 / 727 aserciones PASS (`0` fallos)** en **12 suites** (incluye `TestM5LivingWorlds`) |
| **Auditoría continua de colisiones** | **20 / 20 niveles WIN — `8.743` ticks auditados — `0` colisiones** |
| **Fase A (Correcciones críticas)** | Cero líneas horizontales/costuras en avalanchas (`981 → 0` en L20 Ultra, `215 → 0` en L13 Alta), sonido granular infinito corregido mediante `consume_extraction_events()` + `SoundFX.AudioState`, y ciclo completo transferencia → salida de vehículos → victoria |
| **Fase B (Prototipo Pixel Art Cozy)** | Prototipo original jugable en *Playa de las Cerezas* y *Bosque de las Luciérnagas* (`PixelArtSprites` + `PixelPlayfieldView`), conmutable en vivo en Ajustes (*Miniatura 3D* vs *Pixel Art*) sin alterar la arena de alta densidad ni las postales ilustradas |
| **Fase C (Mapa del Viaje Navegable)** | `TravelMapOverlay` con 2 regiones vivas + horizonte de destinos `3–10`, avatar chibi animado de Camila caminando entre niveles y flujo continuo partida ↔ mapa |
| **Fase D (Postales y Álbum)** | Ceremonia a gran tamaño `PostcardRevealModal` (sin temporizador, confirmación manual con animación al Diario, estrictamente idempotente) + Diario rediseñado como Álbum de Recuerdos |
| **Pureza de la app para Camila** | **Cero botones Dev / Editor / Playground** en Menú o Ajustes; herramientas internas M4 excluidas de la APK vía `exclude_filter` |
| **Validación física Android (`0.6.3-m5`)** | **Pendiente** (`adb devices -l` no detectó ningún teléfono conectado durante la compilación; actualización compatible `adb install -r` conservando el guardado local) |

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

---

## 3. Bloqueos y próximos pasos

- **Bloqueos actuales:** Ninguno técnico; pendiente validación física en el teléfono Android de Jesús/Camila (`0.6.3-m5`) para confirmar en vivo las correcciones críticas y decidir si el prototipo Pixel Art se adopta como dirección artística definitiva.
- **Próximo paso:** Esperar auditoría y retroalimentación de la prueba física antes de integrar PR #6 en `main` o iniciar **M6 — ASMR & Audio**.
