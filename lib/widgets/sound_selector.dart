import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/battery_provider.dart';
import '../models/notification_sound.dart';
import '../navigation/route_observer.dart';

/// Widget para seleccionar el tono de notificación con control de ciclo de vida
class SoundSelector extends StatefulWidget {
  const SoundSelector({super.key});

  @override
  State<SoundSelector> createState() => _SoundSelectorState();
}

class _SoundSelectorState extends State<SoundSelector> with RouteAware {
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
          margin: const EdgeInsets.all(16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          color: Colors.white.withOpacity(0.05),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Título
                Row(
                  children: [
                    Icon(
                      Icons.music_note_rounded,
                      color: Theme.of(context).primaryColor,
                      size: 24,
                    ),
                    const SizedBox(width: 12),
                    Text(
                      'Tono de Notificación',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                // Lista de sonidos
                ...provider.availableNotificationSounds.map((sound) {
                  final isSelected =
                      provider.selectedNotificationSound == sound;
                  return _SoundTile(
                    sound: sound,
                    isSelected: isSelected,
                    onTap: () => provider.selectNotificationSound(sound),
                    onPreview: () => provider.previewSound(sound),
                    onStopPreview: provider.isPreviewPlaying
                        ? provider.stopSound
                        : null,
                    onDelete: sound.type == SoundType.custom
                        ? () => provider.removeCustomSound(sound)
                        : null,
                  );
                }).toList(),

                const SizedBox(height: 12),

                // Botón para agregar sonido personalizado
                OutlinedButton.icon(
                  onPressed: provider.addCustomSound,
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Agregar Sonido Personalizado'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Theme.of(context).primaryColor,
                    side: BorderSide(color: Theme.of(context).primaryColor),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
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

/// Widget de un elemento de sonido en la lista
class _SoundTile extends StatelessWidget {
  final NotificationSound sound;
  final bool isSelected;
  final VoidCallback onTap;
  final VoidCallback onPreview;
  final VoidCallback? onStopPreview;
  final VoidCallback? onDelete;

  const _SoundTile({
    required this.sound,
    required this.isSelected,
    required this.onTap,
    required this.onPreview,
    this.onStopPreview,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 6),
      decoration: BoxDecoration(
        color: isSelected
            ? Theme.of(context).primaryColor.withOpacity(0.2)
            : Colors.white.withOpacity(0.03),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isSelected
              ? Theme.of(context).primaryColor
              : Colors.white.withOpacity(0.1),
          width: 2,
        ),
      ),
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        leading: Icon(
          isSelected
              ? Icons.radio_button_checked
              : Icons.radio_button_unchecked,
          color: isSelected ? Theme.of(context).primaryColor : Colors.white54,
        ),
        title: Text(
          sound.name,
          style: TextStyle(
            color: isSelected ? Colors.white : Colors.white70,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
          ),
        ),
        subtitle: sound.type == SoundType.custom
            ? const Text(
                'Personalizado',
                style: TextStyle(color: Colors.white38, fontSize: 12),
              )
            : null,
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Botón de previsualización
            if (sound.type != SoundType.system)
              IconButton(
                icon: const Icon(Icons.play_circle_outline),
                color: Theme.of(context).primaryColor,
                onPressed: onPreview,
                tooltip: 'Previsualizar',
              ),
            if (onStopPreview != null)
              IconButton(
                icon: const Icon(Icons.stop_circle_outlined),
                color: Colors.orangeAccent,
                onPressed: onStopPreview,
                tooltip: 'Detener',
              ),
            // Botón de eliminar (solo para personalizados)
            if (onDelete != null)
              IconButton(
                icon: const Icon(Icons.delete_outline),
                color: Colors.red[300],
                onPressed: onDelete,
                tooltip: 'Eliminar',
              ),
          ],
        ),
      ),
    );
  }
}
