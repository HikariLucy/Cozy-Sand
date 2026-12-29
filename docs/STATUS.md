# Cozy Sand — Estado del Proyecto (`STATUS.md`)

**Última actualización:** 2026-12-29  
**Repositorio oficial:** https://github.com/HikariLucy/Cozy-Sand  
**Rama principal (`main`):** Consolidada con **M0 + M1 + M2 + M3 + M3 Hotfix + M4 (`eb87509`)**  
**Hito activo (listo para auditoría, sin merge automático a `main`):** **M5 — Visual Experience & Themed Destinations** (`feat/m5-visual-travel-experience`, PR #6, Pre-release `v0.6.0-m5`)

---

## 1. Estado actual en `feat/m5-visual-travel-experience` (`v0.6.0-m5`)

| Campo | Valor |
| :--- | :--- |
| **Hito actual** | **M5 — Visual Experience & Themed Destinations** (**100 % completado, detenido para auditoría**) |
| **Versión Android / Tag** | **`0.6.0-m5` (`versionCode=7`)** — Pre-release `v0.6.0-m5` (APK `33,86 MB` + `SHA256SUMS.txt`) |
| **SHA256 APK (`cozy-sand-m5-debug.apk`)** | `7E4552BC0C4F8464EFC2C4A53B9DE7B54FC1E99F8F5D96187F42B63EF780187B` |
| **Motor verificado** | Godot `4.8.stable.official.6b1d9928d` (`gl_compatibility`, GDScript tipado estático) |
| **Suite headless (`tests/run_tests.gd`)** | **559 / 559 aserciones PASS (`0` fallos)** en 9 suites (M0–M5) |
| **Auditoría continua de colisiones** | **20 / 20 niveles WIN — `24.618` ticks auditados — `0` colisiones** |
| **Destinos y niveles jugables** | **20 niveles jugables** en 2 destinos con ambientación propia (*Playa de las Cerezas* `1–10` + *Bosque de las Luciérnagas* `11–20`) + **8 perfiles visuales preparados** (Destinos `3–10`, honestamente marcados *Próximamente*) |
| **Postales de Camila** | **4 postales originales ilustradas** (Niveles 5, 10, 15 y 20) + 2 distintivos de capítulo |
| **Pureza de la app para Camila** | **Cero botones Dev / Editor / Playground** en Menú o Ajustes; herramientas internas M4 conservadas en el repo y excluidas de la APK vía `exclude_filter` |
| **Validación física Android (`0.6.0-m5`)** | **Pendiente** (`adb devices -l` no detectó ningún teléfono conectado durante el cierre de M5; actualización compatible `adb install -r` conservando el guardado local) |

---

## 2. Estado de ramas, PRs y Releases

- **`main`:** `eb87509c13da37ff5c16e2c9d9f20e31ac69ad0f` (PRs `#1`, `#2`, `#3`, `#4` y `#5` integrados preservando historial completo).
- **`feat/m5-visual-travel-experience`:** PR #6 en borrador (`--base main`) con M5 completo.
- **GitHub Releases Android (pre-releases descargables, sin GitHub Actions):**
  - `v0.3.0-m2` (`versionCode=3`)
  - `v0.4.1-m3` (`versionCode=5` — M3 + Hotfix crítico de tráfico)
  - `v0.5.0-m4` (`versionCode=6` — M4 Level Intelligence + 20 niveles + 4 postales)
  - `v0.6.0-m5` (`versionCode=7` — M5 Visual Experience, vehículos miniatura 3D, tipografía Fredoka, 10 perfiles de destinos, app limpia para Camila)

---

## 3. Bloqueos y próximos pasos

- **Bloqueos actuales:** Ninguno técnico; solo queda pendiente la prueba física en teléfono Android (`0.6.0-m5`) cuando el propietario conecte el dispositivo.
- **Próximo paso:** Esperar auditoría de ChatGPT y autorización del propietario antes de integrar PR #6 en `main` o iniciar **M6 — ASMR & Audio**.
