# AGENTS.md — Reglas Permanentes para Agentes de Desarrollo

Este documento define las normas obligatorias para cualquier agente o colaborador técnico que trabaje en **Cozy Sand**.

---

## 1. Identidad del proyecto y alcance

- **Cozy Sand** es un videojuego móvil Android de rompecabezas de estacionamiento + estación de 5 espacios + recolección de arena granular de colores, inspirado en *Sandy Bus: ASMR Masterpiece*.
- **No** convertir el proyecto en un sandbox de dibujo libre ni en un simulador de partículas genérico.
- Respetar estrictamente el **hito activo** del roadmap (`docs/ROADMAP.md`). **No avanzar** al siguiente hito sin aprobación explícita tras auditoría.

## 2. Principios no negociables del producto

- Cero publicidad, cero micropagos, cero vidas limitadas artificialmente.
- Funcionamiento 100% offline con guardado local.
- Orientación vertical (resolución lógica base `720 × 1280`), controles táctiles, adaptación a múltiples relaciones de aspecto y *safe areas*.
- Puzzles estratégicos reales: nunca permitir niveles que se resuelvan tocando vehículos al azar.
- **Autoría interna de niveles y pureza de la app para Camila (vigente desde M5):**
  - El editor visual (`scenes/tools/`), solucionador (`scripts/solver/`), validador, generador asistido y laboratorios técnicos (`scenes/playground/`) son **herramientas internas de desarrollo** utilizadas por Antigravity; permanecen en el repositorio, pero **nunca** deben exponerse mediante botones `Dev` ni accesos desde Ajustes o Menú en la experiencia de juego.
  - Excluir dichas herramientas internas de las exportaciones Android de distribución mediante `exclude_filter` en `export_presets.cfg`.
  - No incluir modo creativo ni generación procedural en tiempo de ejecución: todos los niveles publicados son archivos fijos, versionados y verificados contra `PuzzleSession` real.
- Todo contenido (código, arte, audio, niveles) debe ser original o tener licencias compatibles y documentadas.

## 3. Reglas tecnológicas

- **Motor único:** Godot 4.x estable (actualmente `4.8-stable`). No usar Unity, React, Vite, TypeScript ni webviews/navegadores como motor del juego.
- **Lenguaje:** GDScript con **tipado estático** en todas las variables, parámetros y tipos de retorno (`var x: int`, `func foo(a: float) -> bool:`).
- **Renderizador:** `gl_compatibility` (Compatibility) mientras se priorice compatibilidad Android de gama media.
- **Simulación granular:** Autómata celular 2D sobre estructuras compactas (`PackedByteArray` / `PackedInt32Array`). **Prohibido** crear un nodo `RigidBody2D` o `Sprite2D` por cada grano de arena.
- **Separación estricta de capas:**
  - La lógica pura (`scripts/sand/sand_simulation.gd`, `scripts/vehicles/vehicle_blocker.gd`, futuras reglas de puzzle y solver) **no** debe depender del árbol visual ni de nodos de renderizado, para permitir ejecución determinista y pruebas headless.
  - Los niveles deben vivir como recursos/datos desacoplados del código del motor.
- **Sin dependencias externas injustificadas:** No añadir plugins, addons de terceros ni librerías sin justificación documentada.

## 4. Calidad, rendimiento y honestidad técnica

- **No inventar evidencias, benchmarks, capturas ni resultados de pruebas.** Todo dato reportado debe provenir de ejecuciones reales y reproducibles.
- **No extrapolar rendimiento de escritorio a Android.** Siempre etiquetar explícitamente el hardware y sistema operativo de cada medición.
- Mantener la semilla determinista (`RandomNumberGenerator` con semilla explícita) en toda simulación comprobable por tests.
- Toda funcionalidad crítica nueva debe incluir pruebas automatizadas ejecutables con `godot --headless`.

## 5. Reglas de Git, flujo de trabajo y sincronización continua con GitHub

**Repositorio oficial:** `https://github.com/HikariLucy/Cozy-Sand`

### Política permanente de flujo de ramas, integración en `main` y releases

- **Cada hito comienza desde `main` actualizado** (`git fetch origin` y crear la rama desde `origin/main`).
- **Los avances intermedios se publican en una rama temática `feat/*`** (`feat/m0-foundation`, `feat/m1-...`, `feat/m4-...`).
- **Tras la auditoría y aprobación del hito, integrar en `main`** respetando el orden y conservando el historial de commits (sin `squash` ni `rebase` destructivo que rompa la ascendencia).
- **Mantener `main` funcional y actualizado** (verificando siempre que el proyecto abre y pasa la suite de regresión al clonarlo).
- **Publicar GitHub Releases Android en hitos relevantes** con la APK verificada y su SHA256, sin utilizar GitHub Actions.
- **No eliminar ramas históricas** hasta comprobar que sus cambios están integrados y existe autorización del propietario.
- **No iniciar una integración mientras otro proceso esté modificando activamente la rama correspondiente.**

### Política obligatoria de sincronización continua (vigente desde M0)

- **Publicar avances funcionales en GitHub durante el desarrollo**, no solamente al finalizar cada hito.
- **Realizar commits atómicos** después de cada subhito verificable (formato Conventional Commits: `docs:`, `feat:`, `test:`, `chore:`, `fix:`, `perf:`).
- **Ejecutar `git push` después de cada commit relevante** en la rama activa.
- **Mantener actualizado el PR en borrador** correspondiente al hito activo conforme se suman subhitos, pruebas y evidencias.
- **Actualizar `README.md`, `docs/ROADMAP.md` y los informes técnicos (`docs/reports/<HITO>.md`)** conforme avance el proyecto.
- **Mantener actualizado `docs/STATUS.md`** con el hito actual, porcentaje estimado de avance, funcionalidades implementadas, pruebas, bloqueos y próximos pasos.
- **Publicar capturas reales** de las mejoras visuales y **evidencias verificables** de las pruebas ejecutadas.
- **Registrar los resultados de compilación Android** (éxitos, versiones de SDK/JDK y cualquier bloqueo exacto).
- **Verificar siempre que el SHA local coincida con el SHA remoto** tras cada `git push` (`git rev-parse HEAD` == `git rev-parse origin/<rama>`).

### Reglas estrictas de seguridad e higiene en Git

- **Nunca** ejecutar `git add .` ni `git add -A`. Añadir archivos de forma explícita (`git add <ruta1> <ruta2>`).
- **Prohibido** hacer `force push`.
- **Prohibido** realizar merges o eliminar ramas sin autorización expresa del propietario tras auditoría del hito.
- **Prohibido** utilizar GitHub Actions (`.github/workflows/`) ni Codex Cloud sin autorización expresa.
- **Prohibido** publicar o versionar credenciales, secretos, contraseñas, certificados, keystores (`*.keystore`, `*.jks`), `export_credentials.cfg`, cachés `.godot/` o binarios compilados (`*.apk`, `*.aab`).

## 6. Reglas de entorno

- **No** instalar herramientas globales ni modificar configuraciones globales del sistema (`PATH`, `git config --global`, registros) sin autorización expresa del propietario.
- Documentar siempre las versiones exactas de herramientas y cualquier bloqueo del entorno en `docs/reports/<HITO>.md`.
