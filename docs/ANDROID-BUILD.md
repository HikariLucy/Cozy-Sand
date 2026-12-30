# Cozy Sand — Guía de Compilación y Exportación Android

> **Estado en M0:** Preset de exportación Android configurado (`export_presets.cfg`, sin secretos ni credenciales). Ver sección 5 para el estado exacto de las herramientas en el equipo de desarrollo y el resultado de exportación debug.

---

## 1. Requisitos de plataforma objetivo

- **Plataforma principal:** Android (arm64-v8a; opcionalmente armeabi-v7a si se requiere compatibilidad extendida).
- **Orientación:** Vertical (`portrait`).
- **Renderizador:** `gl_compatibility` (OpenGL ES 3.0 en Android).
- **Red / Permisos:** Ningún permiso de Internet obligatorio; funcionamiento 100% offline.
- **Seguridad y Git:** **Nunca** guardar en Git keystores (`*.keystore`, `*.jks`), contraseñas, certificados personales ni `export_credentials.cfg`.

---

## 2. Dependencias requeridas para compilar APK debug

1. **Godot 4.8-stable** (editor/CLI).
2. **Plantillas de exportación de Godot 4.8-stable** instaladas en:
   - Windows: `%APPDATA%\Godot\export_templates\4.8.stable\`
   - Linux: `~/.local/share/godot/export_templates/4.8.stable/`
3. **OpenJDK 17** (`JAVA_HOME` apuntando al JDK 17; `java` y `keytool` disponibles).
4. **Android SDK** (`ANDROID_HOME` o ruta configurada en Godot Editor Settings) con:
   - `platform-tools` (`adb`)
   - `build-tools` (p. ej. `34.0.0` / `36.0.0`)
   - `platforms` (p. ej. `android-35`)
5. **Debug keystore local** (autogenerado por Android SDK/Studio en `~/.android/debug.keystore`, nunca versionado).

---

## 3. Configuración del preset (`export_presets.cfg`)

El archivo `export_presets.cfg` define el preset `"Android Debug"` con:

- `platform="Android"`
- `package/unique_name="com.hikarilucy.cozysand"`
- `package/name="Cozy Sand"`
- `architectures/arm64-v8a=true`
- `screen/immersive_mode=false` (mantiene barras respetando *safe areas*, configurable en M5/M9)
- `permissions/internet=false` (offline por diseño)
- `keystore/debug=""` / `keystore/release=""` (vacíos en Git; cada entorno usa el `debug.keystore` local configurado en Editor Settings de Godot o variables locales no versionadas).

---

## 4. Comandos de exportación APK debug local

### Windows (PowerShell)

```powershell
New-Item -ItemType Directory -Force -Path build\android | Out-Null
& "<RUTA_GODOT>\Godot_v4.8-stable_win64_console.exe" --headless --path . --export-debug "Android Debug" build/android/cozy-sand-m0-debug.apk
```

### Linux

```bash
mkdir -p build/android
godot --headless --path . --export-debug "Android Debug" build/android/cozy-sand-m0-debug.apk
```

> El directorio `build/` y todos los archivos `*.apk` / `*.aab` están ignorados en `.gitignore`.

---

## 5. Diagnóstico y compilación Android en M1

| Componente | Estado detectado | Detalle |
| :--- | :--- | :--- |
| **JDK 17** | Disponible | Eclipse Adoptium Temurin `17.0.21.1+2` (`JAVA_HOME=C:\Program Files\Eclipse Adoptium\jdk-17.0.21.10002-hotspot\`) |
| **Android SDK** | Completo (M1) | `ANDROID_HOME=C:\Users\FGS\AppData\Local\Android\Sdk` (`build-tools`: `34.0.0`, `36.0.0`, **`36.1.0`**; `platforms`: `android-35`, **`android-36`**, `android-37.0`; **`cmdline-tools/latest`**) |
| **ADB** | Disponible en SDK | `C:\Users\FGS\AppData\Local\Android\Sdk\platform-tools\adb.exe` (`37.0.3`, sin modificar `PATH` global) |
| **Debug Keystore** | Disponible local | `C:\Users\FGS\.android\debug.keystore` (fuera de Git) |
| **Godot 4.8-stable + Templates** | Disponible | `%USERPROFILE%\Tools\godot-4.8-stable` y `%APPDATA%\Godot\export_templates\4.8.stable` |

> **Nota M1.7:** Con autorización expresa del propietario se instalaron los paquetes oficiales faltantes de Google (`build-tools/36.1.0`, `platforms/android-36` y `cmdline-tools/latest`) dentro del SDK local sin modificar variables globales ni credenciales.
> **APK debug M1 generada y verificada localmente (no versionada en Git):**
> - Archivo: `build/android/cozy-sand-m1-debug.apk`
> - Versión: `0.2.0-m1` (`versionCode=2`, `com.hikarilucy.cozysand`, `arm64-v8a`, `permissions/internet=false`)
> - Tamaño: `26,44 MB` (`27.726.154 bytes`)
> - SHA256: `97BCA14734FF77395CFF3BC878CD58E1147898D82D1C67E490501A495C816F0A`

---

## 6. Instrucciones para instalar `cozy-sand-m1-debug.apk` en un teléfono Android

### Opción A — Instalación por USB con ADB (recomendada para pruebas)
1. En el teléfono Android, habilitar **Opciones de desarrollador** (*Ajustes → Acerca del teléfono → pulsar 7 veces en Número de compilación*) y activar **Depuración por USB**.
2. Conectar el teléfono al PC mediante cable USB y aceptar el aviso *"¿Permitir depuración por USB?"* en la pantalla del dispositivo.
3. Verificar conexión e instalar desde PowerShell:
   ```powershell
   & "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe" devices
   & "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe" install -r build\android\cozy-sand-m1-debug.apk
   ```

### Opción B — Instalación directa desde el teléfono (sin ADB)
1. Copiar `build/android/cozy-sand-m1-debug.apk` al almacenamiento interno del teléfono (por USB MTP o transferencia local).
2. Abrir la app **Archivos** (*Files*) en el teléfono y tocar `cozy-sand-m1-debug.apk`.
3. Si Android lo solicita, conceder permiso temporal de *"Instalar apps desconocidas"* para el gestor de archivos y pulsar **Instalar**.
4. Abrir **Cozy Sand** (no requiere conexión a Internet).

Los resultados exactos de compilación (tamaño, versión, SHA256 y estado de pruebas en dispositivo) se documentan en `docs/reports/M1.md` y `docs/reports/M2.md`.

---

## 7. Compilación Android en M2 (`0.3.0-m2`)

- **Archivo local (no versionado en Git):** `build/android/cozy-sand-m2-debug.apk`
- **Package ID:** `com.hikarilucy.cozysand`
- **Versión:** `0.3.0-m2` (`versionCode=3`)
- **Arquitectura / Red / Orientación:** `arm64-v8a` • `permissions/internet=false` (100% offline) • Orientación vertical (`handheld/orientation=1`)
- **Tamaño:** `29,38 MB` (`30.812.220 bytes`)
- **SHA256:** `4BFFC212BE5C210B33EFAE065928D7216A0875323F38A514557DFF31A8CF4AD3`
- **Estado de validación física:** **Ejecutada y aprobada en Xiaomi `24115RA8EG`** (Android 16, `1220×2712`, Qualcomm Adreno 810, `OpenGL ES 3.2 - Compatibility`, `0` errores/crashes en `logcat`, Nivel 1 jugado y completado a `7861/7861` granos + Nivel 2 activo con chorros y montículos 3D verificados).

### Comando de exportación M2 (PowerShell)
```powershell
New-Item -ItemType Directory -Force -Path build\android | Out-Null
& "C:\Users\FGS\Tools\godot-4.8-stable\Godot_v4.8-stable_win64_console.exe" --headless --path . --export-debug "Android Debug" "build/android/cozy-sand-m2-debug.apk"
```

### Instalación en el teléfono al regresar
```powershell
& "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe" install -r build\android\cozy-sand-m2-debug.apk
```
*(O copiar `build\android\cozy-sand-m2-debug.apk` al almacenamiento interno e instalar desde la app Archivos.)*

---

## 8. Compilación Android en M3 (`0.4.0-m3`)

- **Archivo local (no versionado en Git):** `build/android/cozy-sand-m3-debug.apk`
- **Package ID:** `com.hikarilucy.cozysand` (conservado para actualización directa sobre M2 con migración automática `v1 → v2` de `SaveManager`)
- **Versión:** `0.4.0-m3` (`versionCode=4`)
- **Arquitectura / Red / Orientación:** `arm64-v8a` • `permissions/internet=false` (100% offline) • Orientación vertical (`handheld/orientation=1`) • `gl_compatibility`
- **Tamaño:** `31,53 MB` (`33.061.949 bytes`)
- **SHA256:** `B923E434E83D3611B3D92B18909E93637804E391DBD1F93FE0AE6A8F55C9A245`
- **Estado de validación física:** **Pendiente de prueba física en dispositivo** (`adb devices -l` no detectó ningún teléfono conectado durante el cierre de M3; la APK quedó firmada, verificada y lista para instalación inmediata con `adb install -r` conservando el guardado M2 real del propietario).

### Comando de exportación M3 (PowerShell)
```powershell
New-Item -ItemType Directory -Force -Path build\android | Out-Null
& "C:\Users\FGS\Tools\godot-4.8-stable\Godot_v4.8-stable_win64_console.exe" --headless --path . --export-debug "Android Debug" "build/android/cozy-sand-m3-debug.apk"
```

### Instalación y actualización sin pérdida de progreso (PowerShell / ADB)
```powershell
& "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe" devices -l
& "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe" install -r build\android\cozy-sand-m3-debug.apk
```
*(El modificador `-r` actualiza la app conservando `user://cozy_sand_save.json` para que `SaveManager` migre automáticamente el progreso M2 a formato v2 con respaldo `.bak`.)*

---

## 9. Compilación Android en M3 Hotfix (`0.4.1-m3`)

- **Archivo local (no versionado en Git):** `build/android/cozy-sand-m3-hotfix-0.4.1-debug.apk`
- **Package ID:** `com.hikarilucy.cozysand`
- **Versión:** `0.4.1-m3` (`versionCode=5`)
- **Tamaño:** `31,54 MB` (`33.070.141 bytes`)
- **SHA256:** `148C903948AC020DC98EB170C261A16F93F6A8FEB94907015FE7FACE15095D56`
- **GitHub Pre-release:** https://github.com/HikariLucy/Cozy-Sand/releases/tag/v0.4.1-m3 (URL pública verificada `HTTP 200 OK`)
- **Validación física:** Pendiente (sin dispositivo conectado por ADB).

---

## 10. Compilación Android en M4 (`0.5.0-m4`)

- **Archivo local (no versionado en Git):** `build/android/cozy-sand-m4-debug.apk`
- **Package ID:** `com.hikarilucy.cozysand` (conservado; actualización sin pérdida de datos sobre `0.3.0-m2` / `0.4.1-m3`)
- **Versión:** `0.5.0-m4` (`versionCode=6`)
- **Arquitectura / Red / Orientación:** `arm64-v8a` • `permissions/internet=false` (100% offline) • Orientación vertical (`handheld/orientation=1`) • `gl_compatibility`
- **Tamaño:** `33,81 MB` (`35.453.616 bytes`)
- **SHA256:** `3B42B23F5A403F7618C569944EC87F74BFDD920D2078031F3BAEAE8F6F04B8F9`
- **GitHub Pre-release:** https://github.com/HikariLucy/Cozy-Sand/releases/tag/v0.5.0-m4
- **Validación física:** Pendiente (`adb devices -l` no detectó ningún teléfono conectado durante el cierre de M4).

### Comando de exportación M4 (PowerShell)
```powershell
New-Item -ItemType Directory -Force -Path build\android | Out-Null
& "C:\Users\FGS\Tools\godot-4.8-stable\Godot_v4.8-stable_win64_console.exe" --headless --path . --export-debug "Android Debug" "build/android/cozy-sand-m4-debug.apk"
```

### Actualización por ADB conservando datos
```powershell
& "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe" install -r build\android\cozy-sand-m4-debug.apk
```

---

## 11. Compilación Android en M5 (`0.6.0-m5`)

- **Archivo local (no versionado en Git):** `build/android/cozy-sand-m5-debug.apk`
- **Package ID:** `com.hikarilucy.cozysand` (conservado; firma debug idéntica para actualización directa sobre `0.3.0-m2` / `0.4.1-m3` / `0.5.0-m4` preservando `SaveManager` v2)
- **Versión:** `0.6.0-m5` (`versionCode=7`)
- **Arquitectura / Red / Orientación:** `arm64-v8a` • `permissions/internet=false` (100% offline) • Orientación vertical (`handheld/orientation=1`) • `gl_compatibility`
- **Exclusión de herramientas internas (`exclude_filter`):** `tests/*,tools/*,docs/*,*.md,scenes/tools/*,scripts/tools/*,scenes/playground/*,scripts/solver/*` (la APK final de Camila excluye editor visual interno, solver y laboratorios de desarrollo)
- **Tamaño:** `33,86 MB` (`35.509.702 bytes`)
- **SHA256:** `7E4552BC0C4F8464EFC2C4A53B9DE7B54FC1E99F8F5D96187F42B63EF780187B`
- **GitHub Pre-release:** https://github.com/HikariLucy/Cozy-Sand/releases/tag/v0.6.0-m5
- **Validación física:** **Pendiente** (`adb devices -l` no detectó ningún teléfono conectado durante el cierre de M5).

### Comando de exportación M5 (PowerShell)
```powershell
New-Item -ItemType Directory -Force -Path build\android | Out-Null
& "C:\Users\FGS\Tools\godot-4.8-stable\Godot_v4.8-stable_win64_console.exe" --headless --path . --export-debug "Android Debug" "build/android/cozy-sand-m5-debug.apk"
```

### Actualización por ADB conservando progreso y postales
```powershell
& "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe" devices -l
& "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe" install -r build\android\cozy-sand-m5-debug.apk
```

---

## 12. Compilación Android en M5 Iteración Game Feel & Sand Density (`0.6.1-m5`)

- **Archivo local (no versionado en Git):** `build/android/cozy-sand-m5-feel-debug.apk`
- **Package ID:** `com.hikarilucy.cozysand` (misma firma debug; actualización sin pérdida de progreso sobre `0.6.0-m5` y anteriores)
- **Versión:** `0.6.1-m5` (`versionCode=8`)
- **Novedades clave para prueba física de Camila:** Movimiento dash adaptativo `4×–6×` más rápido con estelas y polvo + arena de alta densidad **`Alta 2×2` (~32k granos por defecto)** y perfiles comparables (`Estándar 1×` / `Alta 2×2` / `Ultra 3×3`) en Ajustes.
- **Tamaño:** `33,88 MB` (`35.526.263 bytes`)
- **SHA256:** `97267D578EFFB2585FE9E803DE98D4C54DA426EB4273E76BEF39DBC95709E833`
- **GitHub Pre-release:** https://github.com/HikariLucy/Cozy-Sand/releases/tag/v0.6.1-m5
- **Validación física:** **Pendiente** (`adb devices -l` sin dispositivo conectado al compilar).

### Actualización directa conservando progreso
```powershell
& "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe" install -r build\android\cozy-sand-m5-feel-debug.apk
```

---

## 13. Compilación Android en M5 Iteración Mobile Game UI & Artistic Identity (`0.6.2-m5`)

- **Archivo local (no versionado en Git):** `build/android/cozy-sand-m5-ui-debug.apk`
- **Package ID:** `com.hikarilucy.cozysand` (misma firma debug; actualización directa sin pérdida de progreso sobre `0.6.1-m5`, `0.6.0-m5` y versiones previas)
- **Versión:** `0.6.2-m5` (`versionCode=9`)
- **Arquitectura / Red / Orientación:** `arm64-v8a` • `permissions/internet=false` (100 % offline) • Orientación vertical (`handheld/orientation=1`) • `gl_compatibility`
- **Exclusión de herramientas internas (`exclude_filter`):** `tests/*,tools/*,docs/*,*.md,scenes/tools/*,scripts/tools/*,scenes/playground/*,scripts/solver/*`
- **Novedades clave:** Rediseño integral ***Cozy Sand Craft*** (Menú inmersivo a pantalla completa con diorama vivo de vehículos, 17 íconos vectoriales SDF originales `CozyIcons`, botones *candy-glaze* con *squash & stretch*, Camino Serpentino de Niveles, modal dedicado de Pausa, diálogo seguro de Confirmación de Reinicio y pantalla celebratoria de Victoria con rayos solares, confeti y 3 estrellas), conservando intactos el dash `4×–6×` y la densidad `Alta 2×2` por defecto.
- **Tamaño:** `33,92 MB` (`35.563.638 bytes`)
- **SHA256:** `3D3452F774ED1C4EAFBB352B1A1BB3052E982E24AAA657B626DC630A3CF104E8`
- **GitHub Pre-release:** https://github.com/HikariLucy/Cozy-Sand/releases/tag/v0.6.2-m5
- **Validación física:** **Pendiente** (`adb devices -l` sin dispositivo conectado al compilar).

### Comando de exportación `0.6.2-m5` (PowerShell)
```powershell
New-Item -ItemType Directory -Force -Path build\android | Out-Null
& "C:\Users\FGS\Tools\godot-4.8-stable\Godot_v4.8-stable_win64_console.exe" --headless --path . --export-debug "Android Debug" "build/android/cozy-sand-m5-ui-debug.apk"
```

### Actualización directa por ADB conservando progreso
```powershell
& "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe" install -r build\android\cozy-sand-m5-ui-debug.apk
```

---

## 14. Compilación Android en M5 Iteración Living Worlds & Travel Journey (`0.6.3-m5`)

- **Archivo local (no versionado en Git):** `build/android/cozy-sand-m5-living-worlds-debug.apk`
- **Package ID:** `com.hikarilucy.cozysand` (misma firma debug; actualización directa sin pérdida de progreso sobre `0.6.2-m5` y versiones previas)
- **Versión:** `0.6.3-m5` (`versionCode=10`)
- **Arquitectura / Red / Orientación:** `arm64-v8a` • `permissions/internet=false` (100 % offline) • Orientación vertical (`handheld/orientation=1`) • `gl_compatibility`
- **Exclusión de herramientas internas (`exclude_filter`):** `tests/*,tools/*,docs/*,*.md,scenes/tools/*,scripts/tools/*,scenes/playground/*,scripts/solver/*`
- **Novedades clave:** Corrección crítica de artefactos granulares (`0` líneas horizontales en L13/L20 a `1×`/`2×2`/`3×3`), eliminación del sonido granular infinito (`SoundFX.AudioState` + `consume_extraction_events()`), ciclo completo transferencia → salida de vehículos → victoria, **Prototipo Pixel Art Cozy** conmutable en vivo en Ajustes (*Playa de las Cerezas* y *Bosque de las Luciérnagas*), **Mapa Visual Navegable del Viaje** con avatar chibi de Camila y **Ceremonia de Revelación de Postales** a gran tamaño + Álbum de Recuerdos.
- **Tamaño:** `33,98 MB` (`35.625.818` bytes)
- **SHA256:** `6148073562B750D6EFA9BE514F31115C328BB867B5A0086890E99B6AA19C3506`
- **GitHub Pre-release:** https://github.com/HikariLucy/Cozy-Sand/releases/tag/v0.6.3-m5
- **Validación física:** **Pendiente** (`adb devices -l` sin dispositivo conectado al compilar).

### Comando de exportación `0.6.3-m5` (PowerShell)
```powershell
New-Item -ItemType Directory -Force -Path build\android | Out-Null
& "C:\Users\FGS\Tools\godot-4.8-stable\Godot_v4.8-stable_win64_console.exe" --headless --path . --export-debug "Android Debug" "build/android/cozy-sand-m5-living-worlds-debug.apk"
```

### Actualización directa por ADB conservando progreso
```powershell
& "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe" install -r build\android\cozy-sand-m5-living-worlds-debug.apk
```


---

## 15. Compilación Android en M8 — Rewards, Memories & Progression (`0.9.0-m8`)

- **Archivo local (no versionado en Git):** `build/android/cozy-sand-m8-rewards-progression-v0.9.0-debug.apk`
- **Package ID:** `com.hikarilucy.cozysand` (misma firma debug; actualización directa sin pérdida de progreso sobre `0.8.1-m7` (`versionCode=17`), `0.8.0-m7` (`versionCode=16`) y versiones previas, con migración automática e idempotente `SaveManager` v2 → v3)
- **Versión:** `0.9.0-m8` (`versionCode=18`)
- **Arquitectura / Red / Orientación:** `arm64-v8a` • `permissions/internet=false` (100 % offline) • Orientación vertical (`handheld/orientation=1`) • `gl_compatibility`
- **Exclusión de herramientas internas (`exclude_filter`):** `tests/*,tools/*,docs/*,*.md,scenes/tools/*,scripts/tools/*,scenes/playground/*,scripts/solver/*`
- **Firma verificada (`apksigner` / `build-tools/36.0.0`):** `Verifies` (`v2=true`, `v3=true`, `1` firmante)
- **Tamaño:** `51,66 MiB` (`54.168.102 bytes`)
- **SHA256:** `738578bf25d9c20cae1986cc2fc4016724b82b4e1803e9c37c2dac0228dc8a5b`
- **GitHub Pre-release:** https://github.com/HikariLucy/Cozy-Sand/releases/tag/v0.9.0-m8
- **Validación física:** **Pendiente** (`adb devices -l` sin dispositivo conectado al compilar).

### Comando de exportación `0.9.0-m8` (PowerShell)
```powershell
New-Item -ItemType Directory -Force -Path build\android | Out-Null
& "C:\Users\FGS\Tools\godot-4.8-stable\Godot_v4.8-stable_win64_console.exe" --headless --path . --export-debug "Android Debug" "build/android/cozy-sand-m8-rewards-progression-v0.9.0-debug.apk"
```

### Actualización directa por ADB conservando progreso y activando migración v2 → v3
```powershell
& "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe" install -r build\android\cozy-sand-m8-rewards-progression-v0.9.0-debug.apk
```


---

## 16. Compilación Android en M9 — Garage Challenge & The Cozy Garage Collection (`0.10.0-m9`)

- **Archivo local (no versionado en Git):** `build/android/cozy-sand-m9-garage-challenge-v0.10.0-debug.apk`
- **Package ID:** `com.hikarilucy.cozysand` (misma firma debug SHA-256 `5a089e00cb1157a3c2d9713699924ffb8f8479211c53f6f09454d98035f9ac66`; actualización directa sin pérdida de progreso sobre `0.9.0-m8` (`versionCode=18`) y anteriores)
- **Versión:** `0.10.0-m9` (`versionCode=19`)
- **Arquitectura / Red / Orientación:** `arm64-v8a` • `permissions/internet=false` (100 % offline) • Orientación vertical (`handheld/orientation=1`) • `gl_compatibility`
- **Exclusión de herramientas internas (`exclude_filter`):** `tests/*,tools/*,docs/*,*.md,scenes/tools/*,scripts/tools/*,scenes/playground/*,scripts/solver/*`
- **Firma verificada (`apksigner` / `build-tools/36.1.0`):** `Verifies` (`v2=true`, `v3=true`, `1` firmante)
- **Tamaño:** `51,85 MiB` (`54.368.429 bytes`)
- **SHA256:** `f2292b6054846a0e01effd75111bbf7e29ed484940d979fc6363a5138027c2e6`
- **GitHub Pre-release:** https://github.com/HikariLucy/Cozy-Sand/releases/tag/v0.10.0-m9
- **Validación física:** **VALIDACIÓN FÍSICA ANDROID PENDIENTE** (`adb devices -l` sin dispositivo conectado al compilar).

### Actualización directa por ADB conservando progreso de M8 y Arcade
```powershell
& "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe" install -r build\android\cozy-sand-m9-garage-challenge-v0.10.0-debug.apk
```
