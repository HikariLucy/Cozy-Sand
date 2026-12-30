# Cozy Sand — Estado del Proyecto (`STATUS.md`)

**Última actualización:** 2026-12-29  
**Repositorio oficial:** https://github.com/HikariLucy/Cozy-Sand  
**Rama principal (`main`):** Consolidada con **M0 + M1 + M2 + M3 + M3 Hotfix + M4 (`eb87509`)**  
**Hito activo (sin merge automático a `main`):** **M7 — Complete Arcade Campaign (100 Niveles, 10 Destinos, 20 Postales, 10 Distintivos)** (`feat/m5-visual-travel-experience`, Draft PR #6, Pre-release **`v0.8.0-m7`**)

---

## 1. Estado actual en `feat/m5-visual-travel-experience` (`v0.8.0-m7`)

| Campo | Valor |
| :--- | :--- |
| **Hito actual** | **M7 — Complete Arcade Campaign** (**100 % completado** en rama de PR #6; pendiente de auditoría y prueba física Android antes de integrar en `main`) |
| **Versión Android / Tag** | **`0.8.0-m7` (`versionCode=16`)** — Pre-release `v0.8.0-m7` (APK `51,54 MB` + `SHA256SUMS.txt` + Video demo 20 s) |
| **SHA256 APK (`cozy-sand-m7-complete-campaign-v0.8.0-debug.apk`)** | `17F7C13796CA4856487FE4979EE1E701C2B14FC304E2C9EB904998685F7F87CB` |
| **Motor verificado** | Godot `4.8.stable.official.6b1d9928d` (`gl_compatibility`, GDScript tipado estático) |
| **Suite headless (`tests/run_tests.gd`)** | **`1.562 / 1.562` aserciones PASS (`0` fallos)** en **15 suites** (incluye `TestM2Puzzle` sobre 100 niveles + trampas de derrota y `TestM7CompleteCampaign` con 228 aserciones) |
| **Auditoría continua de colisiones (30 Hz)** | **`100 / 100` niveles WIN — `50.852` ticks — `0` colisiones (`PASS`)** |
| **Auditoría completa de dificultad (100 niveles)** | **`100 / 100` válidos (`LevelValidator`) — `100 / 100` WIN — `222.424` ticks — `0` colisiones — `0` bloqueos técnicos** (`84` firmas estructurales distintas; ver `docs/LEVEL-CATALOG-100.md` y `docs/DIFFICULTY-REPORT.md`) |
| **Campaña Arcade Completa (M7)** | **100 niveles jugables** en **10 destinos temáticos** (*Playa de las Cerezas* → *Hogar, dulce hogar*), **20 postales ilustradas de Camila** (Niveles 5..100), **10 distintivos de destino** y **Ceremonia Gran Final de Campaña (`CampaignFinaleModal`)** al superar el Nivel 100 conservando acceso libre a todos los niveles y recuerdos |
| **Hotfix tráfico diagonal (M7)** | Comprobación de las 4 esquinas OBB en `road_inner_rect` (`grow(-1.60)`) para vehículos `EXITING_LOT`, eliminando bloqueos de vehículos a 45° en el anillo perimetral (`0` colisiones y `0` bloqueos en los 100 niveles) |
| **Escalabilidad LRU (10 destinos / 100 niveles / 20 postales)** | Cachés LRU acotadas: `PixelBiomeAtlas` (`wang <= 3`, `vistas <= 4`), `SoundFX` (`ambients <= 3` con guarda de 192 muestras Android-safe), `TravelMapOverlay` (`viewport culling` + `baked_regions <= 4`), `TravelDiaryView` (miniaturas `440 px` + liberación de full-res al cerrar zoom). Memoria estática `75,0–85,8 MB` |
| **Estabilidad y hotfixes preservados** | Hotfix `v0.7.1-m5` (crash audio Nivel 21), hotfix `v0.7.2-m5` (derrota por piso sellado en Alta/Ultra + transición automática Victoria → Mapa), aislamiento `CanvasLayer` modal, -12,5 % dash, 3 densidades de arena y **Miniatura 3D** preservada como opción en Ajustes |
| **Rendimiento medido escritorio (Vega 10, GPU real)** | Nivel 100 en vivo: Estándar `44,1 FPS` (`22,66 ms`) · Alta `2×2` `23,4–30,4 FPS` (`32,85–42,71 ms`) · Ultra `3×3` `22,1–25,6 FPS` (`39,04–45,23 ms`) · Movie Maker 24 FPS: CPU `7,94 ms/f`, GPU `14,62 ms/f` |
| **Validación física Android (`0.8.0-m7`)** | **Pendiente** (`adb devices -l` no detectó teléfono conectado; APK `versionCode=16` instalable sobre `v0.7.2-m5` conservando partidas, ajustes y postales) |

---

## 2. Estado de ramas, PRs y Releases

- **`main`:** `eb87509c13da37ff5c16e2c9d9f20e31ac69ad0f` (PRs `#1`, `#2`, `#3`, `#4` y `#5` integrados preservando historial completo).
- **`feat/m5-visual-travel-experience`:** Draft PR #6 (`--base main`, `MERGEABLE` / `CLEAN`, sin merge automático).
- **GitHub Releases Android (pre-releases descargables, sin GitHub Actions):**
  - `v0.3.0-m2` (`versionCode=3`)
  - `v0.4.1-m3` (`versionCode=5`)
  - `v0.5.0-m4` (`versionCode=6`)
  - `v0.6.0-m5` (`versionCode=7`) → `v0.6.5-m5` (`versionCode=12`)
  - `v0.7.0-m5` (`versionCode=13` — World Expansion 50 niveles / 5 destinos / 10 postales)
  - `v0.7.1-m5` (`versionCode=14` — Hotfix crash Android Etapa 21)
  - `v0.7.2-m5` (`versionCode=15` — Hotfix pantalla Derrota + Victoria → Mapa)
  - **`v0.8.0-m7`** (`versionCode=16` — **Complete Arcade Campaign: 100 niveles, 10 destinos, 20 postales, 10 distintivos, Ceremonia Gran Final y caché LRU escalable**)

---

## 3. Bloqueos y próximos pasos

- **Bloqueos técnicos:** Ninguno.
- **Pendiente de validación humana:** Prueba física en Android de la APK `v0.8.0-m7` por Jesús y Camila + auditoría para autorizar la integración de PR #6 en `main`.
- **Próximos hitos planificados:** **M8 — Rewards, Memories & Progression** y **M9 — Garage Challenge** (no iniciados hasta aprobación de M7).
