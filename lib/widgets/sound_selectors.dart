import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/battery_provider.dart';
import '../models/notification_sound.dart';
import '../navigation/route_observer.dart';

/// Widget para seleccionar el tono de notificación
class NotificationSoundSelector extends StatefulWidget {
  const NotificationSoundSelector({super.key});

  @override
  State<NotificationSoundSelector> createState() =>
      _NotificationSoundSelectorState();
}

class _NotificationSoundSelectorState extends State<NotificationSoundSelector>
    with RouteAware {
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    appRouteObserver.subscribe(this, ModalRoute.of(context)! as PageRoute);
  }

  @override
  void dispose() {
    appRouteObserver.unsubscribe(this);
    final provider = context.read<BatteryProvider>();
    if (provider.isPreviewPlaying) provider.stopSound();
    super.dispose();
  }

  @override
  void didPushNext() {
    final provider = context.read<BatteryProvider>();
    if (provider.isPreviewPlaying) provider.stopSound();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<BatteryProvider>(
      builder: (context, provider, _) {
        return Card(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          color: Colors.white.withOpacity(0.05),
          elevation: 4,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Sonido de Notificación',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 16),
                ...provider.availableNotificationSounds.map((sound) {
                  final isSelected =
                      provider.selectedNotificationSound == sound;
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      _getIconForSound(sound),
                      color: isSelected
                          ? Theme.of(context).primaryColor
                          : Colors.white54,
                    ),
                    title: Text(
                      sound.name,
                      style: TextStyle(
                        color: isSelected ? Colors.white : Colors.white70,
                        fontWeight: isSelected
                            ? FontWeight.w600
                            : FontWeight.normal,
                      ),
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (sound.type == SoundType.custom)
                          IconButton(
                            icon: const Icon(Icons.delete, color: Colors.red),
                            onPressed: () =>
                                _confirmDelete(context, provider, sound),
                            tooltip: 'Eliminar',
                          ),
                        IconButton(
                          icon: const Icon(Icons.play_arrow),
                          color: Theme.of(context).primaryColor,
                          onPressed: () => provider.previewSound(sound),
                          tooltip: 'Previsualizar',
                        ),
                      ],
                    ),
                    onTap: () => provider.selectNotificationSound(sound),
                  );
                }),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: provider.addCustomSound,
                  icon: const Icon(Icons.add),
                  label: const Text('Agregar sonido personalizado'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Theme.of(context).primaryColor,
                    foregroundColor: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  IconData _getIconForSound(NotificationSound sound) {
    switch (sound.type) {
      case SoundType.system:
        return Icons.notifications;
      case SoundType.asset:
        return Icons.music_note;
      case SoundType.custom:
        return Icons.person;
    }
  }

  Future<void> _confirmDelete(
    BuildContext context,
    BatteryProvider provider,
    NotificationSound sound,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Eliminar sonido'),
        content: Text('¿Deseas eliminar "${sound.name}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await provider.removeCustomSound(sound);
    }
  }
}

/// Widget para seleccionar el tono de alarma
class AlarmSoundSelector extends StatefulWidget {
  const AlarmSoundSelector({super.key});

  @override
  State<AlarmSoundSelector> createState() => _AlarmSoundSelectorState();
}

class _AlarmSoundSelectorState extends State<AlarmSoundSelector>
    with RouteAware {
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    appRouteObserver.subscribe(this, ModalRoute.of(context)! as PageRoute);
  }

  @override
  void dispose() {
    appRouteObserver.unsubscribe(this);
    final provider = context.read<BatteryProvider>();
    if (provider.isPreviewPlaying) provider.stopSound();
    super.dispose();
  }

  @override
  void didPushNext() {
    final provider = context.read<BatteryProvider>();
    if (provider.isPreviewPlaying) provider.stopSound();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<BatteryProvider>(
      builder: (context, provider, _) {
        return Card(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          color: Colors.white.withOpacity(0.05),
          elevation: 4,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Sonido de Alarma',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 16),
                ...provider.availableAlarmSounds.map((sound) {
                  final isSelected = provider.selectedAlarmSound == sound;
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      Icons.alarm,
                      color: isSelected
                          ? Theme.of(context).primaryColor
                          : Colors.white54,
                    ),
                    title: Text(
                      sound.name,
                      style: TextStyle(
                        color: isSelected ? Colors.white : Colors.white70,
                        fontWeight: isSelected
                            ? FontWeight.w600
                            : FontWeight.normal,
                      ),
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (sound.type == SoundType.custom)
                          IconButton(
                            icon: const Icon(Icons.delete, color: Colors.red),
                            onPressed: () =>
                                provider.removeCustomAlarmSound(sound),
                            tooltip: 'Eliminar',
                          ),
                        IconButton(
                          icon: const Icon(Icons.play_arrow),
                          color: Theme.of(context).primaryColor,
                          onPressed: () => provider.previewSound(sound),
                          tooltip: 'Previsualizar',
                        ),
                      ],
                    ),
                    onTap: () => provider.selectAlarmSound(sound),
                  );
                }),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: provider.addCustomAlarmSound,
                  icon: const Icon(Icons.add),
                  label: const Text('Agregar alarma personalizada'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Theme.of(context).primaryColor,
                    foregroundColor: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
