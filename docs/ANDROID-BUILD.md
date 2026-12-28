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

## 5. Diagnóstico real del entorno M0

| Componente | Estado detectado | Detalle |
| :--- | :--- | :--- |
| **JDK 17** | Disponible | Eclipse Adoptium Temurin `17.0.21.1+2` (`JAVA_HOME=C:\Program Files\Eclipse Adoptium\jdk-17.0.21.10002-hotspot\`) |
| **Android SDK** | Parcial (bloqueo puntual) | `ANDROID_HOME=C:\Users\FGS\AppData\Local\Android\Sdk` (`build-tools` 34.0.0 y 36.0.0; `platforms` android-35 y android-37.0). **Falta `build-tools/36.1.0`** requerido por Godot `4.8-stable` |
| **ADB** | Disponible en SDK | `C:\Users\FGS\AppData\Local\Android\Sdk\platform-tools\adb.exe` (`37.0.3`, no agregado al `PATH` global) |
| **Debug Keystore** | Disponible local | `C:\Users\FGS\.android\debug.keystore` (fuera de Git) |
| **cmdline-tools** | No instalado | Necesario si se desea instalar `build-tools;36.1.0` por CLI (`sdkmanager`); alternativa directa: Android Studio SDK Manager |
| **Godot 4.8-stable + Templates** | Obtenido con autorización en M0 | Descarga portátil en `%USERPROFILE%\Tools\godot-4.8-stable` y plantillas en `%APPDATA%\Godot\export_templates\4.8.stable` |

### Bloqueo detectado y pasos exactos para resolverlo

Al ejecutar `--export-debug "Android Debug" build/android/cozy-sand-m0-debug.apk`, Godot `4.8-stable` validó correctamente JDK 17, `ANDROID_HOME`, `debug.keystore` y plantillas `4.8.stable`, pero detuvo la exportación con el error exacto:

```text
No se encuentra el paquete del SDK de Android «build-tools/36.1.0».
```

**Pasos exactos para solucionarlo (requiere modificación del Android SDK del equipo):**

1. Abrir **Android Studio → Settings → Languages & Frameworks → Android SDK → SDK Tools**.
2. Marcar **Show Package Details** (esquina inferior derecha).
3. Expandir **Android SDK Build-Tools** y marcar **36.1.0**, luego pulsar **Apply**.
   - *(Alternativa CLI si se instala `cmdline-tools`: ejecutar `sdkmanager "build-tools;36.1.0"`).*
4. Re-ejecutar el comando de exportación debug de la sección 4 para generar `build/android/cozy-sand-m0-debug.apk`.

El resultado completo de la verificación se encuentra en `docs/reports/M0.md`.
