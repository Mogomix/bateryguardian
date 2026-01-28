# Battery Guardian 🔋⚡

<div align="center">

![Flutter](https://img.shields.io/badge/Flutter-3.9.2-02569B?logo=flutter)
![Dart](https://img.shields.io/badge/Dart-3.9.2-0175C2?logo=dart)
![Android](https://img.shields.io/badge/Android-7.0+-3DDC84?logo=android)
![License](https://img.shields.io/badge/License-MIT-green)
![Version](https://img.shields.io/badge/Version-1.0.0-blue)

**Monitor inteligente de batería que protege la vida útil de tu dispositivo alertándote cuando alcanza el 100% de carga.**

[Features](#-características) • [Instalación](#-instalación) • [Arquitectura](#-arquitectura) • [Contribuir](#-contribuir)

</div>

---

## 🎯 ¿Por qué Battery Guardian?

Mantener tu dispositivo enchufado después de alcanzar el 100% **degrada la batería** con el tiempo. Battery Guardian te alerta exactamente cuando alcanzas la carga completa, ayudándote a:

- 🔋 **Prolongar la vida útil** de tu batería
- ⚡ **Reducir el estrés** de carga constante al 100%
- 📊 **Monitorear tu historial** de sesiones de carga
- 🔔 **Personalizar alertas** según tus preferencias

## ✨ Características

### 🎯 Core Features
- **Monitoreo Inteligente en Background**: Servicio foreground optimizado que se activa automáticamente al conectar el cargador
- **Alarma de Pantalla Completa**: Alerta imposible de ignorar al llegar al 100%
- **Detección Automática**: Sin necesidad de abrir la app, inicia monitoreo al enchufar
- **Recordatorios Periódicos**: Configurables (3-15 min) si olvidas desconectar

### 🎨 Personalización
- **Sonidos Personalizables**: Sistema, assets incluidos, o archivos propios
- **Previsualización Rápida**: Escucha sonidos antes de seleccionarlos
- **Mensajes Personalizados**: Configura el texto de la alarma
- **Tema Dark Mode Profundo**: Interfaz moderna con verde neón vibrante (#00FFA3)

### 📊 Análisis y Estadísticas
- **Historial de Cargas**: Registra cada sesión con fecha, duración y nivel inicial/final
- **Exportación CSV**: Descarga tus datos para análisis externo
- **Compartir Sesiones**: Envía estadísticas por cualquier app

### ⚡ Optimización
- **Polling Inteligente**: Solo monitorea mientras está cargando
- **Exclusión de Optimización de Batería**: Garantiza monitoreo confiable
- **Intervalos Configurables**: 5-60 segundos según tus necesidades

## 📱 Screenshots

> _TODO: Agregar screenshots de: Home, Alarma, Configuración, Historial_

## 🚀 Instalación

### Prerrequisitos

- **Flutter SDK**: 3.9.2 o superior
- **Android SDK**: API 24+ (Android 7.0+)
- **Dispositivo físico**: Recomendado para probar funcionalidades de batería

### Clonar e Instalar

### Clonar e Instalar

```bash
# Clonar el repositorio
git clone https://github.com/tu-usuario/battery-guardian.git
cd battery-guardian

# Instalar dependencias
flutter pub get

# Conectar dispositivo Android y verificar
flutter devices

# Ejecutar en modo debug
flutter run

# O compilar APK de release
flutter build apk --release
```

La APK estará en: `build/app/outputs/flutter-apk/app-release.apk`

## 🏗️ Arquitectura

### Stack Tecnológico

- **Framework**: Flutter 3.9.2 con Material Design 3
- **Lenguaje**: Dart 3.9.2
- **Plataforma Nativa**: Kotlin para Android
- **Estado**: Provider pattern
- **Persistencia**: SharedPreferences
- **Background Tasks**: flutter_foreground_task

### Estructura del Proyecto

```
lib/
├── main.dart                    # Entry point + configuración de tema
├── models/                      # Modelos de datos (ChargeSession, NotificationSound)
├── providers/                   # Estado global (BatteryProvider)
├── screens/                     # Pantallas de la UI
│   ├── home_screen.dart        # Dashboard principal
│   ├── alarm_screen.dart       # Alarma full-screen
│   ├── settings_screen.dart    # Configuración
│   ├── history_screen.dart     # Historial de cargas
│   └── ...
├── services/                    # Lógica de negocio
│   ├── battery_monitor_service.dart
│   ├── notification_service.dart
│   ├── alarm_service.dart
│   └── ...
├── widgets/                     # Componentes reutilizables
├── theme/                       # Sistema de diseño (AppColors)
└── background/                  # Handlers para tareas en background

android/
└── app/src/main/kotlin/
    └── com/batterymonitor/battery_guardian/
        ├── MainActivity.kt             # Canales nativos (alarma, optimización)
        ├── ChargingReceiver.kt        # BroadcastReceiver para ACTION_POWER_CONNECTED
        └── AlarmFullscreenActivity.kt # Activity full-screen para alarma
```

### Flujo Principal

1. **Detección de Carga**: `ChargingReceiver` detecta `ACTION_POWER_CONNECTED`
2. **Activación**: Guarda flag en SharedPreferences y lanza MainActivity
3. **Inicialización**: Flutter lee flag y activa `BatteryProvider` con `forceStart: true`
4. **Monitoreo**: `BatteryMonitorService` escucha cambios de nivel/estado
5. **Alarma**: Al llegar a 100%, `AlarmService` lanza `AlarmFullscreenActivity`
6. **Historial**: `ChargeHistoryService` registra sesión completa

### Características Nativas (Kotlin)

- **ChargingReceiver**: BroadcastReceiver que se activa automáticamente al enchufar
- **Method Channels**: Comunicación bidireccional Flutter ↔ Android
  - `battery_guardian/alarm`: Lanzar alarma full-screen
  - `battery_guardian/optimization`: Gestión de optimización de batería
  - `battery_guardian/ringtone`: Reproducción de sonidos del sistema
  - `battery_guardian/charger`: Evento de cargador conectado

## 🧪 Testing

```bash
# Ejecutar todos los tests
flutter test

# Con cobertura
flutter test --coverage

# Tests específicos
flutter test test/providers/battery_provider_test.dart
```

**Cobertura actual**: 7/7 unit tests pasando

## 🎨 Sistema de Diseño

### Paleta de Colores (Dark Mode)

- **Backgrounds**: 
  - Deep: `#030508` (casi negro absoluto)
  - Medium: `#070B14`
  - Light: `#0E1525`
- **Primary**: `#00FFA3` (verde neón vibrante) - Solo para estados positivos
- **Estados**:
  - Success: `#00E676` (verde eléctrico)
  - Warning: `#FFD600` (amarillo vibrante)
  - Danger: `#FF1744` (rojo intenso)
- **Texto**: Jerarquía de 3 niveles (white, #B8B8B8, #6B6B6B)

### Principios de Diseño

1. **Color primario estratégico**: Solo para acciones positivas y confirmaciones
2. **Jerarquía visual clara**: 3 niveles de texto, botones primary/secondary/tertiary
3. **Espaciado consistente**: Múltiplos de 8px
4. **Animaciones intencionales**: Solo para momentos importantes (batería 100%, alarma)

## 📋 Roadmap

- [ ] 🌐 Soporte multiidioma (inglés, portugués)
- [ ] 📊 Gráficos de tendencias de carga
- [ ] 🎯 Límite configurable (ej: alarma al 80%)
- [ ] 🌙 Modo "No Molestar" programado
- [ ] ⚙️ Integración con Tasker/Automate
- [ ] 🔔 Notificación al desenchufar antes del 100%

## 🤝 Contribuir

¡Las contribuciones son bienvenidas! Por favor:

1. Fork el proyecto
2. Crea tu rama de feature (`git checkout -b feature/AmazingFeature`)
3. Commit tus cambios (`git commit -m 'Add: AmazingFeature'`)
4. Push a la rama (`git push origin feature/AmazingFeature`)
5. Abre un Pull Request

### Lineamientos

- Seguir convenciones de código Dart/Flutter
- Agregar tests para nuevas funcionalidades
- Actualizar documentación según corresponda
- Mantener cobertura de tests >80%

## 📄 Licencia

Este proyecto está bajo la Licencia MIT. Ver archivo `LICENSE` para más detalles.

## 👤 Autor

**Victor de Moya**

- GitHub: [@tu-usuario](https://github.com/tu-usuario)

## 🙏 Agradecimientos

- Flutter Team por el excelente framework
- Comunidad de plugins: battery_plus, flutter_local_notifications, etc.
- Material Design 3 por las guías de UI/UX

---

<div align="center">

**⭐ Si este proyecto te ayudó, considera darle una estrella ⭐**

Desarrollado con ❤️ y ☕ usando Flutter

</div>
2. Presiona `F5`
3. Selecciona tu dispositivo Android

### Desde Terminal (PowerShell)

**Opción 1: Automático**
```powershell
cd c:\flutter_projects\battery_guardian
flutter run
```

**Opción 2: Dispositivo Específico**
```powershell
# Ver dispositivos disponibles
flutter devices

# Ejecutar en dispositivo específico (reemplaza DEVICE_ID)
flutter run -d DEVICE_ID
```

**Opción 3: Script Automatizado**
```powershell
.\run_app.ps1
```

### Compilar e Instalar APK
```powershell
# Compilar
flutter build apk --release

# Instalar
adb install build\app\outputs\flutter-apk\app-release.apk
```

## 🔧 Solución de Problemas

### Dispositivo no detectado
```powershell
adb devices
adb kill-server
adb start-server
```

### Error de compilación
```powershell
flutter clean
flutter pub get
flutter run
```

### Permisos de notificación
Android 13+: Acepta el permiso cuando la app lo solicite

## 📁 Estructura

```
lib/
├── main.dart              # Punto de entrada
├── models/                # Modelos de datos
├── providers/             # Gestión de estado
├── services/              # Lógica de negocio
├── screens/               # Pantallas
└── widgets/               # Componentes UI
```

## 🎯 Uso

1. Abre la app
2. Configura tu mensaje y sonidos (notificación y alarma)
3. Activa la alarma al 100% si deseas sonido continuo
4. (Opcional) Activa "Monitoreo en segundo plano" para recibir la alarma aunque cierres la app
5. Observa la estimación de tiempo restante mientras se carga
6. Recibirás notificación y/o alarma cuando llegue al 100%

### Monitoreo en segundo plano
En Configuración activa el switch "Monitoreo en segundo plano". Esto inicia un servicio en primer plano (notificación persistente) que permite detectar la batería al 100% aun con la app cerrada o en segundo plano.

Notas:
- En algunos fabricantes (Xiaomi, Huawei, etc.) puede ser necesario excluir la app de optimización de batería / ahorro de energía.
- El servicio puede detenerse manualmente desde el botón "Detener" de su notificación o desactivando el switch en Configuración.
- Puedes ajustar el intervalo de verificación para equilibrar velocidad de detección vs consumo: menor intervalo = reacción más rápida, mayor intervalo = menor uso.
- Puedes posponer la alarma 5 minutos usando la acción "Snooze 5m" en la notificación de batería llena.

## 📝 Permisos Android

- POST_NOTIFICATIONS - Notificaciones
- VIBRATE - Vibración
- WAKE_LOCK - Monitoreo en segundo plano
- FOREGROUND_SERVICE - Servicio en primer plano (Android 9+)
- RECEIVE_BOOT_COMPLETED - Auto arranque de tarea (optimizado para reinicios)
- REQUEST_IGNORE_BATTERY_OPTIMIZATIONS - Solicitar exclusión de optimización de batería

---

Documentación completa en el archivo completo del README.
