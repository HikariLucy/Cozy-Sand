# Cozy Sand — Estado del Proyecto (`STATUS.md`)

**Última actualización:** 2026-12-28  
**Repositorio oficial:** https://github.com/HikariLucy/Cozy-Sand  
**Rama principal (`main`):** Consolidada con **M0 + M1 + M2 + M3 + M3 Hotfix (`v0.4.1-m3`, commit `6d813f3`)**  
**Hito activo (listo para auditoría, sin merge automático a `main`):** **M4 — Level Intelligence, Editor & Solver** (`feat/m4-level-intelligence`, PR #5, Pre-release `v0.5.0-m4`)

---

## 1. Estado actual en `feat/m4-level-intelligence` (`v0.5.0-m4`)

| Campo | Valor |
| :--- | :--- |
| **Hito actual** | **M4 — Level Intelligence, Editor & Solver** (**100 % completado, detenido para auditoría**) |
| **Versión Android / Tag** | **`0.5.0-m4` (`versionCode=6`)** — Pre-release `v0.5.0-m4` (APK + `SHA256SUMS.txt`) |
| **Motor verificado** | Godot `4.8.stable.official.6b1d9928d` (`gl_compatibility`, GDScript tipado) |
| **Suite headless (`tests/run_tests.gd`)** | **484 / 484 aserciones PASS (`0` fallos)** en 8 suites (M0–M4) |
| **Niveles jugables verificados** | **20 niveles** (*Playa de las Cerezas* `1–10` + *Bosque de las Luciérnagas* `11–20`, `20/20` válidos, `0` colisiones en `64.656` ticks auditados) |
| **Postales de Camila** | **4 postales originales ilustradas** (Niveles 5, 10, 15 y 20) + 2 distintivos de capítulo |
| **Herramientas internas M4** | Formato Schema v2 + RLE/PNG quantizer, `LevelValidator`, `PuzzleSolver` real, `DifficultyAnalyzer`, Editor visual interno (`Ajustes → Opciones de desarrollo`), `LevelGenerator` + exportación `JSON`/`CSV` |
| **Validación física Android (`0.4.1-m3` y `0.5.0-m4`)** | **Pendiente** (`adb devices -l` sin dispositivo conectado; pruebas en Xiaomi Android 16 registradas previamente para `0.3.0-m2` y `0.2.0-m1`) |

---

## 2. Estado de ramas, PRs y Releases

- **`main`:** `6d813f3368e17abcba989b28c65b59b89bf41085` (PRs `#1`, `#2`, `#3` y `#4` integrados conservando historial completo).
- **`feat/m4-level-intelligence`:** PR #5 en borrador (`--base main`) con M4 completo.
- **GitHub Releases Android (pre-releases descargables):**
  - `v0.3.0-m2` (`versionCode=3`)
  - `v0.4.1-m3` (`versionCode=5` — M3 + Hotfix crítico de tráfico)
  - `v0.5.0-m4` (`versionCode=6` — M4 Level Intelligence + 20 niveles + 4 postales)

---

## 3. Bloqueos y próximos pasos

- **Bloqueos actuales:** Ninguno técnico; solo queda pendiente la prueba física en teléfono Android (`0.5.0-m4`) cuando el propietario conecte el dispositivo.
- **Próximo paso:** Esperar auditoría y aprobación de M4 antes de integrar PR #5 en `main` o iniciar **M5 — Visual Experience & Themed Destinations**.
