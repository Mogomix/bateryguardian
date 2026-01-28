import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/battery_provider.dart';
import '../widgets/sound_selectors.dart';
import '../theme/app_colors.dart';
import 'about_screen.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';

/// Pantalla de configuración
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late TextEditingController _messageController;

  @override
  void initState() {
    super.initState();
    final provider = context.read<BatteryProvider>();
    _messageController = TextEditingController(text: provider.customMessage);
  }

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<BatteryProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Configuración'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Sección: Mensaje personalizado
            _buildSectionTitle('Mensaje de notificación'),
            const SizedBox(height: 16),
            _buildMessageEditor(provider),
            const SizedBox(height: 32),

            // Sección: Previsualización
            _buildSectionTitle('Previsualización'),
            const SizedBox(height: 16),
            _buildPreview(provider.customMessage),
            const SizedBox(height: 32),

            // Sección: Recordatorio
            _buildSectionTitle('Recordatorio periódico'),
            const SizedBox(height: 16),
            _buildReminderSettings(provider),
            const SizedBox(height: 32),

            // Sección: Alarma al 100%
            _buildSectionTitle('Alarma de batería completa'),
            const SizedBox(height: 16),
            _buildAlarmSettings(provider),
            const SizedBox(height: 32),

            // Sección: Sonidos
            _buildSectionTitle('Sonidos'),
            const SizedBox(height: 16),
            const NotificationSoundSelector(),
            const SizedBox(height: 16),
            const AlarmSoundSelector(),
            const SizedBox(height: 32),

            // Sección: Monitoreo en segundo plano
            _buildSectionTitle('Monitoreo mientras carga'),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 0),
              child: Text(
                'ℹ️ El servicio de monitoreo solo se activa mientras tu dispositivo está cargando. '
                'Se detiene automáticamente al desconectar el cargador para ahorrar batería.',
                style: TextStyle(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ),
            const SizedBox(height: 20),
            _buildBackgroundMonitoring(provider),
            const SizedBox(height: 32),

            // Sección: Herramientas de prueba
            _buildSectionTitle('Herramientas de prueba'),
            const SizedBox(height: 16),
            _buildTestTools(provider),
            const SizedBox(height: 32),

            // Sección: Sobre la app
            _buildSectionTitle('Sobre la app'),
            const SizedBox(height: 16),
            _buildAboutTile(context),
          ],
        ),
      ),
    );
  }

  Widget _buildBackgroundMonitoring(BatteryProvider provider) {
    return Card(
      elevation: 2,
      color: AppColors.backgroundLight,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SwitchListTile(
              title: const Text('Activar monitoreo'),
              subtitle: const Text(
                'Te avisa cuando tu batería alcance el 100% mientras carga.',
              ),
              value: provider.backgroundMonitoringEnabled,
              onChanged: (value) async {
                await provider.setBackgroundMonitoring(value);
                if (value) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Monitoreo activado 👍'),
                      duration: Duration(seconds: 2),
                    ),
                  );
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Monitoreo desactivado'),
                      duration: Duration(seconds: 2),
                    ),
                  );
                }
                setState(() {});
              },
            ),
            const SizedBox(height: 12),
            FutureBuilder<bool>(
              future: FlutterForegroundTask.isRunningService,
              builder: (context, snapshot) {
                final running = snapshot.data ?? false;
                return Column(
                  children: [
                    Row(
                      children: [
                        Icon(
                          running ? Icons.check_circle : Icons.cancel,
                          color: running ? AppColors.success : AppColors.danger,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          running ? 'Monitoreando tu batería' : 'Inactivo',
                          style: TextStyle(color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                    if (running) ...[
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: () async {
                            await provider.setBackgroundMonitoring(false);
                            await FlutterForegroundTask.stopService();
                            setState(() {});
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Monitoreo detenido'),
                                  duration: Duration(seconds: 2),
                                ),
                              );
                            }
                          },
                          icon: const Icon(Icons.stop),
                          label: const Text('Detener ahora'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.danger,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                              vertical: 16,
                              horizontal: 24,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                );
              },
            ),
            if (provider.backgroundMonitoringEnabled)
              const SizedBox(height: 16),
            if (provider.backgroundMonitoringEnabled)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Intervalo de verificación: ${provider.foregroundIntervalSeconds}s',
                    style: const TextStyle(fontSize: 14, color: Colors.white70),
                  ),
                  Slider(
                    value: provider.foregroundIntervalSeconds.toDouble(),
                    min: 5,
                    max: 60,
                    divisions: 11,
                    label: '${provider.foregroundIntervalSeconds}s',
                    onChanged: (v) async {
                      await provider.setForegroundIntervalSeconds(v.round());
                    },
                  ),
                ],
              ),
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(
                  provider.ignoringBatteryOptimizations
                      ? Icons.battery_alert
                      : Icons.battery_saver,
                  color: provider.ignoringBatteryOptimizations
                      ? Colors.lightGreenAccent
                      : Colors.orangeAccent,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    provider.ignoringBatteryOptimizations
                        ? 'Funcionando correctamente'
                        : 'Necesita permiso especial',
                    style: TextStyle(color: AppColors.textSecondary),
                  ),
                ),
                if (!provider.ignoringBatteryOptimizations)
                  TextButton(
                    onPressed: () async {
                      await provider.requestDisableBatteryOptimizations();
                    },
                    child: Text(
                      'Permitir',
                      style: TextStyle(color: AppColors.primary),
                    ),
                  ),
                TextButton(
                  onPressed: () async {
                    await provider.openBatteryOptimizationSettings();
                  },
                  child: Text(
                    'Ajustes',
                    style: TextStyle(color: AppColors.textSecondary),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.overlayLight,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.overlayMedium),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.info_outline,
                    color: AppColors.textSecondary,
                    size: 20,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'En algunos dispositivos necesitas desactivar restricciones para que el monitoreo funcione correctamente.',
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: Theme.of(context).textTheme.titleLarge?.copyWith(
        fontWeight: FontWeight.bold,
        color: Theme.of(context).colorScheme.primary,
      ),
    );
  }

  Widget _buildAlarmSettings(BatteryProvider provider) {
    return Card(
      elevation: 2,
      color: AppColors.backgroundLight,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SwitchListTile(
              title: const Text('Activar alarma al 100%'),
              subtitle: const Text(
                'Reproducir alarma continua cuando la batería llegue al 100% con cargador conectado',
              ),
              value: provider.alarmEnabled,
              onChanged: (value) {
                provider.setAlarmEnabled(value);
              },
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.warning.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.warning.withOpacity(0.3)),
              ),
              child: Row(
                children: [
                  Icon(Icons.info_outline, color: AppColors.warning, size: 20),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'La alarma sonará continuamente hasta que la desactives o desconectes el cargador.',
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReminderSettings(BatteryProvider provider) {
    return Card(
      elevation: 2,
      color: AppColors.backgroundLight,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SwitchListTile(
              title: const Text('Activar recordatorio'),
              subtitle: const Text(
                'Recibir recordatorios mientras el teléfono esté al 100%',
              ),
              value: provider.reminderEnabled,
              onChanged: (value) {
                provider.setReminder(value, provider.reminderIntervalMinutes);
              },
            ),
            if (provider.reminderEnabled) const SizedBox(height: 16),
            if (provider.reminderEnabled)
              const Text(
                'Intervalo de recordatorio:',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
              ),
            const Divider(),
            SwitchListTile(
              title: const Text('No molestar (noche)'),
              subtitle: const Text(
                'Silencia notificaciones entre 22:00 y 07:00',
              ),
              value: provider.quietHoursEnabled,
              onChanged: (value) {
                provider.setQuietHours(
                  enabled: value,
                  startHour: 22,
                  endHour: 7,
                );
              },
            ),
            if (provider.quietHoursEnabled) const SizedBox(height: 12),
            if (provider.quietHoursEnabled)
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.nightlight_round),
                      label: Text(
                        'Inicio: ${provider.quietStartHour.toString().padLeft(2, '0')}:00',
                      ),
                      onPressed: () async {
                        final picked = await showTimePicker(
                          context: context,
                          initialTime: TimeOfDay(
                            hour: provider.quietStartHour,
                            minute: 0,
                          ),
                        );
                        if (picked != null) {
                          provider.setQuietHours(
                            enabled: provider.quietHoursEnabled,
                            startHour: picked.hour,
                            endHour: provider.quietEndHour,
                          );
                        }
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.wb_sunny_outlined),
                      label: Text(
                        'Fin: ${provider.quietEndHour.toString().padLeft(2, '0')}:00',
                      ),
                      onPressed: () async {
                        final picked = await showTimePicker(
                          context: context,
                          initialTime: TimeOfDay(
                            hour: provider.quietEndHour,
                            minute: 0,
                          ),
                        );
                        if (picked != null) {
                          provider.setQuietHours(
                            enabled: provider.quietHoursEnabled,
                            startHour: provider.quietStartHour,
                            endHour: picked.hour,
                          );
                        }
                      },
                    ),
                  ),
                ],
              ),
            if (provider.reminderEnabled) const SizedBox(height: 12),
            if (provider.reminderEnabled)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _buildIntervalButton(provider, 3),
                  _buildIntervalButton(provider, 5),
                  _buildIntervalButton(provider, 10),
                ],
              ),
            if (provider.reminderEnabled) const SizedBox(height: 12),
            if (provider.reminderEnabled)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Intervalo personalizado'),
                  const SizedBox(height: 8),
                  Slider(
                    value: provider.reminderIntervalMinutes.toDouble(),
                    min: 1,
                    max: 10,
                    divisions: 9,
                    label: '${provider.reminderIntervalMinutes} min',
                    onChanged: (v) {
                      provider.setReminder(true, v.round());
                    },
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildIntervalButton(BatteryProvider provider, int minutes) {
    final isSelected = provider.reminderIntervalMinutes == minutes;
    return ElevatedButton(
      onPressed: () {
        provider.setReminder(provider.reminderEnabled, minutes);
      },
      style: ElevatedButton.styleFrom(
        backgroundColor: isSelected
            ? Theme.of(context).colorScheme.primary
            : Colors.white.withOpacity(0.1),
        foregroundColor: isSelected ? Colors.white : Colors.white70,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
            color: isSelected
                ? Theme.of(context).colorScheme.primary
                : Colors.white.withOpacity(0.3),
          ),
        ),
      ),
      child: Text('$minutes min'),
    );
  }

  Widget _buildMessageEditor(BatteryProvider provider) {
    return Card(
      elevation: 2,
      color: AppColors.backgroundLight,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Escribe el mensaje que aparecerá cuando la batería llegue al 100%:',
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: Colors.white70),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _messageController,
              maxLines: 3,
              maxLength: 200,
              style: TextStyle(fontSize: 16, color: AppColors.textPrimary),
              decoration: InputDecoration(
                hintText: '¡Desconecta el cargador ahora!',
                hintStyle: TextStyle(color: AppColors.textTertiary),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: AppColors.overlayMedium),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: AppColors.overlayMedium),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: AppColors.primary, width: 2),
                ),
                filled: true,
                fillColor: AppColors.overlayLight,
                counterStyle: TextStyle(color: AppColors.textTertiary),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {
                      final message = _messageController.text.trim();
                      if (message.isNotEmpty) {
                        provider.setCustomMessage(message);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Mensaje guardado ✓'),
                            duration: Duration(seconds: 2),
                          ),
                        );
                      }
                    },
                    icon: const Icon(Icons.save),
                    label: const Text('Guardar'),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                ElevatedButton.icon(
                  onPressed: () {
                    _messageController.text = '¡Desconecta el cargador ahora!';
                    provider.setCustomMessage('¡Desconecta el cargador ahora!');
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Mensaje restablecido'),
                        duration: Duration(seconds: 2),
                      ),
                    );
                  },
                  icon: const Icon(Icons.refresh),
                  label: const Text('Restablecer'),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      vertical: 16,
                      horizontal: 20,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPreview(String message) {
    return Card(
      elevation: 2,
      color: AppColors.backgroundLight,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        padding: const EdgeInsets.all(24.0),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: AppColors.primary.withOpacity(0.3),
            width: 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.notifications_active,
                  color: AppColors.primary,
                  size: 24,
                ),
                const SizedBox(width: 12),
                const Text(
                  '🔋 Batería al 100%',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.overlayMedium,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                message.isEmpty ? '¡Desconecta el cargador ahora!' : message,
                style: TextStyle(
                  fontSize: 16,
                  color: AppColors.textPrimary,
                  height: 1.5,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAboutTile(BuildContext context) {
    return Card(
      elevation: 2,
      color: AppColors.backgroundLight,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        leading: Icon(Icons.info_outline, color: AppColors.textSecondary),
        title: Text(
          'Descripción y autoría',
          style: TextStyle(color: AppColors.textPrimary),
        ),
        subtitle: Text(
          'Ver detalles de la app',
          style: TextStyle(color: AppColors.textSecondary),
        ),
        onTap: () {
          Navigator.of(
            context,
          ).push(MaterialPageRoute(builder: (_) => const AboutScreen()));
        },
      ),
    );
  }

  Widget _buildTestTools(BatteryProvider provider) {
    return Card(
      elevation: 2,
      color: AppColors.backgroundLight,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.science, color: Theme.of(context).primaryColor),
                const SizedBox(width: 12),
                const Text(
                  'Simulaciones',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              'Estas acciones sólo sirven para validar rápidamente la alarma y notificación sin esperar a que la batería real llegue al 100%.',
              style: const TextStyle(
                fontSize: 13,
                color: Colors.white70,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: () async {
                await provider.simulateBatteryFull();
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Simulación de batería llena disparada'),
                      duration: Duration(seconds: 2),
                    ),
                  );
                }
              },
              icon: const Icon(Icons.bolt),
              label: const Text('Simular batería llena ahora'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  vertical: 16,
                  horizontal: 20,
                ),
                backgroundColor: Theme.of(context).primaryColor,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'La alarma y notificación aparecerán como si el nivel fuese 100%. Al volver a cambiar físicamente el nivel de batería, el estado se normaliza.',
              style: TextStyle(fontSize: 12, color: Colors.white54),
            ),
          ],
        ),
      ),
    );
  }
}
