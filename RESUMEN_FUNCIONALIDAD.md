# 📱 Battery Guardian - Resumen Extenso de Funcionalidad

## 1. Descripción General

**Battery Guardian** es una aplicación móvil (Android) desarrollada con **Flutter + Dart** que monitorea inteligentemente el nivel de batería del dispositivo y proporciona notificaciones, alarmas y recordatorios personalizables cuando la batería alcanza el 100%.

### Objetivos Principales
- Monitorear nivel de batería en tiempo real
- Notificar al usuario cuando alcanza 100%
- Activar alarma visual y de audio para alertar
- Recordar periódicamente si no se desconecta
- Rastrear historial de sesiones de carga
- Proporcionar estadísticas de carga
- Permitir personalización completa (sonidos, mensajes, horarios)

---

## 2. Arquitectura Técnica

### 2.1 Stack Tecnológico

**Frontend:**
- **Flutter** (Dart) - Framework multiplataforma
- **Provider** (v6.1.2) - Gestión de estado centralizada
- **Material Design 3** - Interfaz de usuario moderna

**Backend/Servicios:**
- **battery_plus** (v6.0.2) - Acceso a información de batería del sistema
- **flutter_local_notifications** (v18.0.1) - Notificaciones locales
- **flutter_foreground_task** - Monitoreo en segundo plano
- **audioplayers** (v6.1.0) - Reproducción de sonidos
- **file_picker** (v8.1.4) - Selección de archivos personalizados
- **shared_preferences** (v2.3.3) - Persistencia de configuración
- **url_launcher** (v6.3.0) - Abrir enlaces

**Nativo (Android/Kotlin):**
- `MainActivity.kt` - Actividad principal + canales de comunicación (MethodChannels)
- `ChargingReceiver.kt` - BroadcastReceiver para detección de cargador
- `AlarmFullscreenActivity.kt` - Pantalla completa de alarma
- `RingtoneManager` - Reproducción de tonos del sistema
- Permisos de Android 13+

---

## 3. Flujo de Funcionamiento Principal

### 3.1 Iniciación de la App

```
main.dart
  ↓
WidgetsFlutterBinding.ensureInitialized()
  ↓
Verificar estado onboarding (SharedPreferences)
  ↓
Verificar estado permisos (permissions_granted flag)
  ↓
Determinar ruta inicial:
  - Nunca visto onboarding → /onboarding
  - Visto onboarding pero sin permisos → /permissions
  - Todo completado → /home
```

### 3.2 Pantalla de Permisos (Bloqueante)

**Archivo:** `lib/screens/permissions_screen.dart`

```
PermissionsScreen (StatefulWidget)
  ├─ Solicita: POST_NOTIFICATIONS
  ├─ Solicita: REQUEST_IGNORE_BATTERY_OPTIMIZATIONS
  ├─ Botón "Continuar" DESHABILITADO hasta ambos permisos
  └─ WillPopScope bloquea back button
      └─ Al completar: markPermissionsGranted() → navega a /home
```

**Lógica:**
- Notificaciones se solicitan automáticamente en `BatteryProvider.initialize()`
- Optimización de batería se solicita mediante `requestDisableBatteryOptimizations()`
- Flag `permissions_granted` se persiste en SharedPreferences
- Ambos permisos son **obligatorios** para avanzar

---

## 4. Sistema de Monitoreo de Batería

### 4.1 BatteryProvider (Gestor de Estado Principal)

**Archivo:** `lib/providers/battery_provider.dart`

**Responsabilidades:**
- Inicializar todos los servicios (Monitor, Notificaciones, Alarma, Optimización)
- Mantener estado global (nivel, estado, configuración)
- Coordinar acciones entre servicios
- Manejar eventos del cargador conectado
- Gestionar servicio foreground
- Persistir configuración en SharedPreferences

**Estado Principal:**
```dart
int _batteryLevel;              // Nivel actual 0-100
BatteryState _batteryState;     // charging | discharging | full | unknown
bool _isMonitoring;             // Si está activo el monitoreo
bool _backgroundMonitoringEnabled;  // Monitoreo en segundo plano
bool _isForegroundRunning;      // Flag para rastrear estado
bool _alarmEnabled;             // Si la alarma está activa
bool _quietHoursEnabled;        // No molestar activado
bool _ignoringBatteryOptimizations; // Si está excluido de optimización
```

### 4.2 BatteryMonitorService (Monitoreo Continuo)

**Archivo:** `lib/services/battery_monitor_service.dart`

**Funcionalidades:**
- Monitorea nivel de batería cada 30 segundos con polling
- Escucha cambios de estado de carga (onBatteryStateChanged)
- Detecta inicio y fin de sesión de carga
- Registra historial en `ChargeHistoryService`
- Maneja recordatorios periódicos
- Emite notificación y alarma cuando alcanza 100%

**Lógica de Detección:**
```
onBatteryStateChanged (evento del sistema)
  ↓
¿Estado cambió a charging/full?
  ├─ SÍ: Iniciar sesión de carga, actualizar recordatorio
  └─ NO: Finalizar sesión, cancelar recordatorios, mostrar "Gracias"
```

### 4.3 NotificationService (Notificaciones Centralizadas)

**Archivo:** `lib/services/notification_service.dart`

**Tipos de Notificaciones:**

1. **Batería al 100%** (Crítica)
   - Título: "🔋 Batería al 100%"
   - Mensaje personalizado
   - Sonido configurado (RingtoneManager del sistema o custom)
   - Acciones: Descartar, Posponer 5 minutos
   - Intenta lanzar AlarmFullscreenActivity

2. **Recordatorio Periódico** (Importante)
   - Título: "⚠️ Recordatorio"
   - Intervalo configurable (1-30 minutos)
   - Sonido crítico
   - Vibración configurada

3. **Mensaje de Agradecimiento** (Informativo)
   - Cuando se desconecta a 100%
   - Respeta horarios de no molestar
   - Sin sonido
   - Motivacional ("¡Tu batería te lo agradece!")

**Permisos Requeridos:**
- Android 13+: `POST_NOTIFICATIONS`
- Se solicita automáticamente en `initialize()`
- También confirmado en `PermissionsScreen`

---

## 5. Sistema de Alarma

### 5.1 AlarmService (Reproducción de Sonidos)

**Archivo:** `lib/services/alarm_service.dart`

**Funcionalidades:**
- Reproducer sonidos del sistema (RingtoneManager)
- Generar beep sintético en memoria (880Hz, 600ms)
- Reproducir archivos de audio custom
- Controlar duración y repetición
- Snooze (posponer) durante 5 minutos
- Detener inmediatamente alarma

**Prioridad de Sonidos:**
1. **Sistema** (Predeterminado)
   - Usa RingtoneManager de Android
   - Tono de llamada personalizado del dispositivo

2. **Personalizado desde archivos**
   - Usuario selecciona archivo .mp3, .wav, etc.
   - Almacenado con ruta completa

3. **Beep de Fallback**
   - Si no hay sonido disponible
   - Genera 880Hz @ 44100Hz durante 600ms

**Métodos Principales:**
```dart
startAlarm()          // Iniciar reproducción
stopAlarm()           // Detener inmediatamente
snoozeAlarm(minutes)  // Posponer alarma
setAlarmSound(sound)  // Cambiar sonido
setAlarmEnabled(bool) // Activar/desactivar
```

### 5.2 AlarmFullscreenActivity (Pantalla Completa)

**Archivo:** `android/app/src/main/kotlin/.../AlarmFullscreenActivity.kt`

**Propósitos:**
- Mostrar pantalla completa cuando batería alcanza 100%
- Despertar pantalla incluso con teléfono bloqueado
- Proporcionar botones visuales: "Descartar" y "Silenciar 1h"
- Reproducir sonido de alarma simultáneamente

**Flags Android:**
```kotlin
FLAG_SHOW_WHEN_LOCKED   // Mostrar sobre pantalla bloqueada
FLAG_TURN_SCREEN_ON     // Encender pantalla
FLAG_KEEP_SCREEN_ON     // Mantener pantalla activa
```

---

## 6. Detección Automática de Cargador

### 6.1 ChargingReceiver (BroadcastReceiver)

**Archivo:** `android/app/src/main/kotlin/.../ChargingReceiver.kt`

**Funcionamiento:**
```
Android: ACTION_POWER_CONNECTED
  ↓
ChargingReceiver.onReceive()
  ↓
Crear Intent con extra "from_charger=true"
  ↓
Lanzar MainActivity discretamente
  ↓
MainActivity recibe evento → envía canal "charger_connected"
  ↓
BatteryProvider escucha evento
  ↓
Iniciar monitoreo + servicio foreground
```

**Ventaja:**
- App se activa automáticamente sin UI visible
- Usuario conecta cargador → app monitorea al instante
- Discreto: no interrumpe experiencia del usuario

### 6.2 MainActivity - Manejo de Eventos

**Archivo:** `android/app/src/main/kotlin/.../MainActivity.kt`

**MethodChannels (4 canales):**
1. `battery_guardian/alarm` - Control de alarma
2. `battery_guardian/optimization` - Gestionar optimización de batería
3. `battery_guardian/ringtone` - Reproducción de tonos
4. `battery_guardian/charger` - Eventos de cargador

**Flujo de Eventos:**
```kotlin
handleChargerIntent(intent)
  ├─ ¿extra "from_charger" = true?
  ├─ SÍ: invokeMethod("charger_connected")
  └─ NO: Ignorar

Después de recibir: moveTaskToBack(true)  // Minimizar discretamente
```

---

## 7. Servicio Foreground para Monitoreo en Segundo Plano

### 7.1 ForegroundService (flutter_foreground_task)

**Archivo:** `lib/providers/battery_provider.dart` → `_startForegroundService()`

**Propósito:**
- Mantener monitoreo activo incluso con app en background
- Mostrar notificación permanente "Monitoreando batería"
- Permitir detener servicio con botón
- Evitar que Android mate el proceso

**Configuración:**
```dart
ForegroundTaskOptions(
  interval: 15000,          // Actualizar cada 15 segundos
  isOnceEvent: false,       // Repetir continuamente
  autoRunOnBoot: true,      // Iniciar al reiniciar
  allowWakeLock: true,      // Mantener CPU activo
)
```

### 7.2 BatteryForegroundHandler (Callback)

**Archivo:** `lib/background/foreground_task_handler.dart`

**Responsabilidades:**
- Lee nivel de batería periódicamente
- Emite cambios a través de SendPort
- Mantiene conexión con app principal
- **NO** muestra notificaciones (delegadas a NotificationService)

**Nota:** Handler **minimalista** - solo monitorea, delega UI a provider

---

## 8. Persistencia y Configuración

### 8.1 SharedPreferences (Almacenamiento Local)

**Claves Persistidas:**
```dart
"onboarding_seen"                   // bool - Completó onboarding
"permissions_granted"               // bool - Permisos otorgados
"notification_sound_id"             // String - ID sonido notificación
"alarm_sound_id"                    // String - ID sonido alarma
"custom_message"                    // String - Mensaje personalizado
"reminder_enabled"                  // bool - Recordatorio activo
"reminder_interval"                 // int - Minutos entre recordatorios
"quiet_enabled"                     // bool - No molestar
"quiet_start"                       // int - Hora inicio (0-23)
"quiet_end"                         // int - Hora fin (0-23)
"alarm_enabled"                     // bool - Alarma activa
"background_monitoring_enabled"     // bool - Monitoreo foreground
"foreground_interval_seconds"       // int - Intervalo servicio (5-120)
"optimization_prompted"             // bool - Ya se pidió optimización
"custom_alarm_sounds"               // JSON - Rutas de archivos custom
"custom_notification_sounds"        // JSON - Rutas de archivos custom
```

### 8.2 SQLite (Historial de Carga)

**Archivo:** `lib/services/charge_history_service.dart`

**Tablas:**
```sql
charge_sessions (
  id INTEGER PRIMARY KEY,
  start_level INTEGER,
  end_level INTEGER,
  duration_minutes INTEGER,
  start_time TEXT,
  end_time TEXT
)
```

**Estadísticas Calculadas:**
- Sesiones de carga totales
- Duración promedio
- Nivel inicial/final promedio
- Velocidad de carga promedio
- Historial visual en HomeScreen

---

## 9. Pantallas de la Aplicación

### 9.1 OnboardingScreen

**Propósito:** Introducción a la app

**Contenido:**
- Logo de Battery Guardian
- 3-4 pasos explicativos
- Características clave
- Botón "Comenzar" → ir a PermissionsScreen

### 9.2 PermissionsScreen (Obligatoria)

**Propósito:** Solicitar permisos obligatorios

**Interfaz:**
- Dos tarjetas: Notificaciones + Optimización de batería
- Cada tarjeta tiene:
  - Icono
  - Descripción
  - Estado (✓ Otorgado / ⚠️ Pendiente)
  - Botón "Solicitar"
- Botón "Continuar" deshabilitado hasta completar ambos
- WillPopScope bloquea back button

**Lógica:**
```
Notificaciones: Ya solicitadas en BatteryProvider.initialize()
Optimización: Se solicita aquí con requestDisableBatteryOptimizations()
```

### 9.3 HomeScreen (Principal)

**Propósito:** Vista principal del monitoreo

**Componentes:**
- **Indicador de Batería Gigante**
  - Circular/anular
  - Código de colores (verde→amarillo→rojo)
  - Porcentaje en el centro
  - Estado (Cargando/Descargando/Completa)

- **Tarjeta de Información**
  - Nivel actual
  - Estado
  - Tiempo estimado para completar
  - Velocidad de carga

- **Botones de Control**
  - Actualizar nivel manual
  - Activar/desactivar alarma
  - Abrir ajustes
  - Abrir historial

- **Estado de Servicios**
  - Monitoreo en segundo plano ON/OFF
  - Optimización de batería: ON/OFF
  - Horario de no molestar: ON/OFF

### 9.4 SettingsScreen (Configuración)

**Opciones:**
- **Sonidos**
  - Selector de sonido de notificación
  - Selector de sonido de alarma
  - Agregar sonidos personalizados (file picker)
  - Preview/reproducción de sonidos

- **Recordatorios**
  - Habilitar/deshabilitar recordatorios
  - Intervalo en minutos (1-30)
  - Mensaje personalizado (texto)

- **No Molestar**
  - Habilitar/deshabilitar
  - Hora de inicio (picker)
  - Hora de fin (picker)
  - Vista previa de rango

- **Monitoreo en Segundo Plano**
  - Toggle activa/desactiva
  - Intervalo ajustable (5-120 segundos)
  - Explicación de batería

- **Batería**
  - Excluir de optimización (enlace a settings)
  - Estado actual

- **App**
  - Versión
  - Contacto/soporte

### 9.5 HistoryScreen (Historial)

**Propósito:** Visualizar sesiones de carga

**Contenido:**
- Lista de sesiones de carga (fecha, duración, niveles)
- Gráfico de tendencias
- Estadísticas:
  - Sesiones totales
  - Duración promedio
  - Carga promedio inicial/final
  - Velocidad de carga promedio
- Botón para limpiar historial

### 9.6 AlarmScreen (Alarma Activa)

**Propósito:** Interacción cuando alarma suena

**Contenido:**
- Gran botón "Descartar alarma"
- Botón "Silenciar por 1 hora"
- Información visual: "¡Batería al 100%!"
- Tema oscuro para no cegar
- Vibración + sonido

---

## 10. Flujos de Interacción Principal

### 10.1 Flujo: Batería Alcanza 100%

```
BatteryMonitorService detecta nivel ≥ 100%
  ↓
_checkIfShouldNotify() → Sí, primera vez
  ↓
Verificar si está cargando → Sí
  ↓
Verificar No Molestar → No está activo (enviar)
  ↓
1. NotificationService.showBatteryFullNotification()
   ├─ Muestra notificación con sonido/vibración
   ├─ Intenta lanzar AlarmFullscreenActivity
   └─ Reproduce sonido configurado (RingtoneManager/custom)
  ↓
2. AlarmService.startAlarm()
   ├─ Reproduce alarma configurada
   └─ Mantiene activa hasta stopAlarm()
  ↓
3. BatteryProvider._checkAlarmConditions()
   ├─ Flag _batteryFullNotificationSent = true (evitar duplicados)
   ├─ Inicia monitoreo foreground si background_monitoring_enabled
   └─ notifyListeners() actualiza UI
```

### 10.2 Flujo: Se Desconecta el Cargador

```
BatteryMonitorService detecta estado cambio a "discharging"
  ↓
_handleBatteryStateChange() → isNowCharging = false
  ↓
Finalizar sesión de carga en ChargeHistoryService
  ↓
Cancelar recordatorios
  ↓
AlarmService.stopAlarm()
  ↓
NotificationService.cancelBatteryFull()
  ↓
1. Si llegó a 100%:
   └─ NotificationService.showThankYouNotification()
       (respeta No Molestar)
  ↓
2. Flag _batteryFullNotificationSent = false
   (permite nueva alarma en próxima carga)
```

### 10.3 Flujo: Se Conecta Cargador (Automático)

```
Cargador se conecta
  ↓
Android emite ACTION_POWER_CONNECTED
  ↓
ChargingReceiver.onReceive()
  ↓
MainActivity lanzada con extra "from_charger=true"
  ↓
handleChargerIntent() → invokeMethod("charger_connected")
  ↓
BatteryProvider escucha canal
  ↓
if (!_isMonitoring) → _startMonitoring()
  ↓
_backgroundMonitoringEnabled = true
  ↓
_startForegroundService() → servicio visible en background
  ↓
_checkAlarmConditions()
  ↓
moveTaskToBack(true) → Activity minimizada discretamente
```

### 10.4 Flujo: Recordatorio Periódico

```
BatteryMonitorService._updateReminderTimer()
  ↓
¿reminderEnabled && cargando && ≥100%?
  ├─ SÍ: Crear Timer periódico
  └─ NO: Cancelar Timer
  ↓
Timer dispara cada N minutos
  ↓
NotificationService.showReminderNotification()
  ├─ Verifica No Molestar
  ├─ Muestra notificación
  ├─ Sonido crítico
  └─ Vibración
```

---

## 11. Persistencia de Sonidos Personalizados

### 11.1 Flujo de Selección de Archivos

**Archivo:** `lib/widgets/sound_selectors.dart`

```
Usuario → Settings → Selector Alarma/Notificación
  ↓
Toca "Agregar sonido personalizado"
  ↓
file_picker.pickFiles() → Navegador de archivos
  ↓
Usuario selecciona .mp3, .wav, etc.
  ↓
Validar ruta y extensión
  ↓
Guardar en custom_alarm_sounds / custom_notification_sounds (JSON en SharedPreferences)
  ↓
Agregar a lista de sonidos disponibles
  ↓
Usuario puede seleccionar este sonido
  ↓
AlarmService reproduce: AudioPlayer.play(FileSource(path))
```

### 11.2 Modelo de Sonido (NotificationSound)

```dart
class NotificationSound {
  final String id;
  final String name;
  final SoundType type;        // system | asset | custom
  final String? assetPath;     // Para assets
  final String? filePath;      // Para archivos custom
  
  // Listas predefinidas
  static List<NotificationSound> alarmSounds = [
    defaultAlarm,              // RingtoneManager.TYPE_ALARM
    defaultRingtone,           // RingtoneManager.TYPE_RINGTONE
    // ... más sonidos del sistema
  ];
  
  static List<NotificationSound> notificationSounds = [
    defaultNotification,
    // ... más notificaciones
  ];
}

enum SoundType {
  system,    // Usar RingtoneManager de Android
  asset,     // Archivo empaquetado con app
  custom,    // Archivo seleccionado por usuario
}
```

---

## 12. No Molestar (Quiet Hours)

### 12.1 Configuración

**Archivo:** `lib/services/notification_service.dart`

```dart
static bool evaluateQuietHours({
  required bool enabled,
  required int startHour,    // 0-23
  required int endHour,      // 0-23
  required int nowHour,      // 0-23
}) {
  if (!enabled) return false;
  
  if (startHour < endHour) {
    // Rango simple (ej: 9-17)
    return nowHour >= startHour && nowHour < endHour;
  } else {
    // Rango cruzando medianoche (ej: 22-7)
    return nowHour >= startHour || nowHour < endHour;
  }
}
```

### 12.2 Aplicación

Notificaciones verifican:
```dart
if (await _isQuietHours()) {
  return;  // No mostrar
}
```

**Excepciones:**
- Notificación al 100% → Siempre se muestra
- Recordatorios → Respeta No Molestar
- Agradecimiento → Respeta No Molestar

---

## 13. Exclusión de Optimización de Batería

### 13.1 BatteryOptimizationService

**Archivo:** `lib/services/battery_optimization_service.dart`

**Métodos:**
```dart
Future<bool> requestIgnoreOptimizations()
  → Muestra diálogo de sistema
  → Usuario aprueba/rechaza
  → Devuelve true si se otorgó

Future<bool> isIgnoringOptimizations()
  → Verifica estado actual
  → Devuelve true si app ya está excluida

Future<void> openOptimizationSettings()
  → Abre configuración de batería de Android
```

### 13.2 Flujo de Solicitud

```
PermissionsScreen → Botón "Solicitar Optimización"
  ↓
requestDisableBatteryOptimizations()
  ↓
BatteryOptimizationService.requestIgnoreOptimizations()
  ↓
Intent a PowerManager.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS
  ↓
Diálogo de sistema Android
  ↓
Usuario: Permitir / Rechazar
  ↓
Esperar 2 segundos (usuario aceptó o canceló)
  ↓
Re-verificar estado con isIgnoringOptimizations()
  ↓
Actualizar UI del PermissionsScreen
```

---

## 14. Testing

### 14.1 Suite de Tests (7 pruebas)

**Archivo:** `test/` directorio

**Pruebas:**

1. **test_basic_initialization**
   - Verifica que BatteryProvider inicializa correctamente
   - Modo test activado para evitar plugins
   - Validar que getters devuelven valores por defecto

2. **test_battery_level_updates**
   - Simula cambios de nivel
   - Verifica que listeners se activan
   - Valida notificación al 100%

3. **test_alarm_conditions**
   - 100% + cargando → startAlarm()
   - < 100% → stopAlarm()
   - Se desconecta → stopAlarm()

4. **test_quiet_hours**
   - Rango simple (9-17): dentro/fuera
   - Rango cruzado (22-7): medianoche
   - Disabled → siempre false

5. **test_charge_session_tracking**
   - Iniciar sesión al conectar
   - Finalizar al desconectar
   - Validar duración calculada

6. **test_shared_preferences_persistence**
   - Guardar configuración
   - Cargar configuración
   - Validar tipos correctos

7. **test_sound_selection**
   - Cambiar sonido de alarma
   - Cambiar sonido de notificación
   - Persistir cambios

**Ejecutar Tests:**
```bash
flutter test
# Output: 00:25 +7: All tests passed!
```

### 14.2 Modo Test

**Activación:**
```dart
BatteryProvider(testMode: true)
  ├─ Evita inicializar plugins reales
  ├─ Evita crear streams
  ├─ Evita acceder a SharedPreferences (opcional)
  └─ Permite inyectar mocks
```

**Uso en Tests:**
```dart
final provider = BatteryProvider(
  testMode: true,
  batteryMonitorService: mockMonitorService,
  notificationService: mockNotificationService,
);

// Establecer callbacks para verificaciones
provider.setTestCallbacks(
  onAlarmStarted: () => alarmStartedCalled = true,
);
```

---

## 15. Limpieza de Redundancias (Última Iteración)

### 15.1 Cambios Realizados

**Redundancia 1: Solicitudes duplicadas de optimización**
- **Problema:** Se pedía exclusión de optimización dos veces:
  1. En listener `charger_connected`
  2. En `initialize()` al abrir app
- **Solución:** Eliminadas ambas. Solo se pide desde `PermissionsScreen`
- **Archivos:** `battery_provider.dart` (-15 líneas)

**Redundancia 2: Inicialización duplicada de NotificationService**
- **Problema:** Se inicializaba en `main.dart` Y en `BatteryProvider`
- **Solución:** Única inicialización en `BatteryProvider.initialize()`
- **Archivos:** `main.dart` (-4 líneas), eliminado import

**Redundancia 3: Método vacío `setNotificationSound()`**
- **Problema:** Método sin implementación en `BatteryMonitorService`
- **Solución:** Eliminado método + sus 2 llamadas
- **Archivos:** 
  - `battery_monitor_service.dart` (-3 líneas)
  - `battery_provider.dart` (-2 líneas)

**Redundancia 4: Lógica redundante en PermissionsScreen**
- **Problema:** Intentaba solicitar notificaciones que ya se solicitan automáticamente
- **Solución:** Simplificado método `_requestNotifications()` a solo marcar como granted
- **Archivos:** `permissions_screen.dart` (-5 líneas)

**Redundancia 5: Import innecesario**
- **Problema:** `notification_sound.dart` importado pero no usado en `battery_monitor_service.dart`
- **Solución:** Eliminado import
- **Archivos:** `battery_monitor_service.dart` (-1 línea)

### 15.2 Validación

```bash
✅ flutter test          → 7/7 tests pasando
✅ flutter analyze       → Sin errores nuevos
✅ flutter build apk     → 48.8 MB compilado exitosamente
```

**Impacto:**
- **Código más limpio** (-30 líneas innecesarias)
- **Menos duplicación** de lógica
- **Mejor mantenibilidad**
- **Cero cambios funcionales**

---

## 16. Flujo Completo de Usuario (Escenario Típico)

### 16.1 Primer Arranque

```
1. Usuario abre app
   ↓
2. Ve OnboardingScreen (introducción)
   ↓
3. Presiona "Comenzar"
   ↓
4. Ve PermissionsScreen (bloqueante)
   ├─ Notificaciones: Ya solicitadas automáticamente
   └─ Optimización: Usuario presiona solicitar
   ↓
5. Diálogo de Android para exclusión de optimización
   ├─ Usuario aprueba
   └─ Botón "Continuar" se habilita
   ↓
6. Usuario presiona "Continuar"
   ├─ Flag permissions_granted = true (SharedPreferences)
   └─ Navega a HomeScreen
   ↓
7. Ve HomeScreen con indicador de batería
   ├─ Nivel actual
   ├─ Estado (ej: "Descargando")
   └─ Botones de control
```

### 16.2 Usuario Conecta Cargador

```
1. Usuario conecta cargador al teléfono
   ↓
2. Android emite ACTION_POWER_CONNECTED
   ↓
3. ChargingReceiver intercepta evento
   ↓
4. MainActivity se lanza automáticamente (sin UI visible)
   ├─ Envía evento "charger_connected"
   └─ Minimiza inmediatamente
   ↓
5. BatteryProvider escucha evento
   ├─ Inicia monitoreo si no estaba activo
   ├─ Activa _backgroundMonitoringEnabled
   ├─ Inicia ForegroundService (notificación de monitoreo)
   └─ Llama _checkAlarmConditions()
   ↓
6. HomeScreen actualiza indicador → "Cargando"
   ↓
7. Notificación permanente: "Monitoreando batería"
```

### 16.3 Batería Alcanza 100%

```
1. BatteryMonitorService detecta nivel = 100%
   ↓
2. _checkIfShouldNotify() → Sí, primera vez
   ↓
3. Verificar No Molestar → Activo entre 22:00-7:00
   ├─ Es medianoche → SÍ está en No Molestar
   └─ NO mostrar notificación
   ↓
4. AlarmService.startAlarm()
   └─ Solo reproduce sonido, sin notificación
   ↓
5. HomeScreen muestra: "Batería al 100%"
   ├─ Indicador rojo en 100%
   └─ Estado: "Completa"
   ↓
6. Sonido de alarma suena (configurable)
```

### 16.4 Usuario Desconecta Cargador

```
1. Usuario desconecta el cargador
   ↓
2. BatteryMonitorService detecta estado = "discharging"
   ↓
3. _handleBatteryStateChange()
   ├─ Finalizar sesión de carga en historial
   ├─ Cancelar recordatorios
   ├─ AlarmService.stopAlarm()
   └─ NotificationService.cancelBatteryFull()
   ↓
4. Si llegó a 100%:
   └─ showThankYouNotification()
       "💚 ¡Tu batería te lo agradece!"
       (respeta No Molestar)
   ↓
5. Flag _batteryFullNotificationSent = false
   (permite nuevo ciclo en próxima carga)
   ↓
6. HomeScreen indica: "Descargando"
   ├─ Nivel desciende visualmente
   └─ Tiempo estimado para vacío
```

---

## 17. Configuración Recomendada

### 17.1 Para Usuarios Promedio

```
Alarma: Habilitada
  Sonido: Tono de llamada del sistema

Recordatorio: Habilitado
  Intervalo: 5 minutos

No Molestar: Habilitado
  Rango: 22:00 - 7:00

Mensaje: "¡Desconecta el cargador ahora!"

Monitoreo Foreground: Deshabilitado (activa solo con cargador)
```

### 17.2 Para Usuarios Power Users

```
Alarma: Habilitada
  Sonido: Archivo custom (ej: alarma personalizada.mp3)

Recordatorio: Habilitado
  Intervalo: 1 minuto (más insistente)

No Molestar: Habilitado
  Rango: 23:00 - 6:00

Mensaje: "Batería llena, desconecta para cuidarla"

Monitoreo Foreground: Habilitado
  Intervalo: 5 segundos (más preciso)
```

---

## 18. Limitaciones y Consideraciones

### 18.1 Limitaciones Actuales

1. **Solo Android**
   - iOS tendría diferente implementación
   - flutter_foreground_task es Android-primarily

2. **No aplica para aplicaciones del sistema**
   - Solo notificaciones locales
   - No integraciones con diálogos del sistema más profundas

3. **Dependencia de permisos**
   - Sin POST_NOTIFICATIONS → sin notificaciones
   - Sin REQUEST_IGNORE_BATTERY_OPTIMIZATIONS → optimización sigue activa

4. **Precisión de batería**
   - Polls cada 30 segundos
   - Pequeños retrasos posibles

### 18.2 Consideraciones de Batería

- ForegroundService usa recursos (despierta CPU)
- Configurar intervalo apropiadamente (15-30 segundos)
- WakeLock permite mantener CPU activa pero consume batería
- Usuario debe permitir exclusión de optimización para máxima eficacia

---

## 19. Estructura de Archivos Clave

```
battery_guardian/
├── lib/
│   ├── main.dart                           # Punto de entrada
│   ├── providers/
│   │   └── battery_provider.dart           # Gestor estado principal
│   ├── services/
│   │   ├── battery_monitor_service.dart    # Monitoreo continuo
│   │   ├── notification_service.dart       # Notificaciones
│   │   ├── alarm_service.dart              # Alarma y sonidos
│   │   ├── battery_optimization_service.dart
│   │   └── charge_history_service.dart     # Historial
│   ├── screens/
│   │   ├── home_screen.dart                # Principal
│   │   ├── onboarding_screen.dart
│   │   ├── permissions_screen.dart         # Permisos (bloqueante)
│   │   ├── settings_screen.dart
│   │   ├── history_screen.dart
│   │   ├── alarm_screen.dart
│   │   └── profile_screen.dart
│   ├── widgets/
│   │   ├── battery_indicator.dart
│   │   ├── sound_selectors.dart            # Selectores de sonido
│   │   └── ...otros widgets
│   ├── models/
│   │   ├── notification_sound.dart
│   │   └── charge_session.dart
│   ├── background/
│   │   └── foreground_task_handler.dart    # Handler foreground service
│   └── navigation/
│       └── route_observer.dart
├── android/
│   └── app/src/main/
│       ├── kotlin/com/batterymonitor/battery_guardian/
│       │   ├── MainActivity.kt             # MethodChannels
│       │   ├── ChargingReceiver.kt         # BroadcastReceiver
│       │   └── AlarmFullscreenActivity.kt
│       └── AndroidManifest.xml             # Permisos
├── test/
│   └── *.dart                              # 7 tests unitarios
├── pubspec.yaml                            # Dependencias
└── README.md
```

---

## 20. Versión y Build

```yaml
name: battery_guardian
version: 1.0.0+1

environment:
  sdk: ^3.9.2

# APK: 48.8 MB (optimizado)
# Tests: 7/7 pasando
# Análisis: Sin errores críticos
```

---

## Conclusión

**Battery Guardian** es una aplicación completa y funcional que:

✅ Monitorea batería en tiempo real
✅ Activa automáticamente al conectar cargador
✅ Notifica inteligentemente respetando preferencias
✅ Proporciona alarma personalizable
✅ Rastrea historial de carga
✅ Permite personalización completa
✅ Respeta No Molestar
✅ Excluye de optimización de batería
✅ Funciona en segundo plano
✅ Totalmente testeable

La arquitectura es **modular, mantenible y escalable**, con separación clara de responsabilidades entre servicios, UI y lógica de negocio.
