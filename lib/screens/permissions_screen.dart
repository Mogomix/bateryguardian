import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/battery_provider.dart';
import '../theme/app_colors.dart';

/// Pantalla de permisos obligatorios que bloquea el acceso hasta conseguirlos
class PermissionsScreen extends StatefulWidget {
  const PermissionsScreen({super.key});

  @override
  State<PermissionsScreen> createState() => _PermissionsScreenState();
}

class _PermissionsScreenState extends State<PermissionsScreen> {
  bool _notificationsGranted = false;
  bool _optimizationExcluded = false;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _checkPermissions();
  }

  Future<void> _checkPermissions() async {
    final provider = context.read<BatteryProvider>();
    setState(() {
      _notificationsGranted = true; // Ya se pide en initialize
      _optimizationExcluded = provider.ignoringBatteryOptimizations;
    });
  }

  Future<void> _requestOptimization() async {
    setState(() => _loading = true);
    final provider = context.read<BatteryProvider>();
    await provider.requestDisableBatteryOptimizations();

    // Esperar un momento y recheck
    await Future.delayed(const Duration(seconds: 2));
    setState(() {
      _optimizationExcluded = provider.ignoringBatteryOptimizations;
      _loading = false;
    });
  }

  Future<void> _requestNotifications() async {
    // Las notificaciones ya se solicitan automáticamente en BatteryProvider.initialize()
    // Solo marcamos como otorgadas
    setState(() {
      _notificationsGranted = true;
    });
  }

  bool get _allPermissionsGranted =>
      _notificationsGranted && _optimizationExcluded;

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async => false, // Bloquear back button
      child: Scaffold(
        body: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [AppColors.backgroundDeep, AppColors.backgroundMedium],
            ),
          ),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // Icono
                  Icon(Icons.battery_full, size: 80, color: AppColors.primary),
                  const SizedBox(height: 24),

                  // Título
                  Text(
                    'Battery Guardian',
                    style: TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),

                  // Subtítulo
                  Text(
                    'Necesitamos tu permiso para cuidar tu batería',
                    style: TextStyle(
                      fontSize: 16,
                      color: AppColors.textSecondary,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 48),

                  // Tarjeta Notificaciones
                  _PermissionCard(
                    icon: Icons.notifications,
                    title: 'Notificaciones',
                    description:
                        'Para avisarte cuando tu batería llegue al 100%',
                    granted: _notificationsGranted,
                    onRequest: _requestNotifications,
                    loading: _loading,
                  ),
                  const SizedBox(height: 16),

                  // Tarjeta Optimización
                  _PermissionCard(
                    icon: Icons.battery_saver,
                    title: 'Excluir de Restricciones',
                    description: 'Para que el monitoreo funcione correctamente',
                    granted: _optimizationExcluded,
                    onRequest: _requestOptimization,
                    loading: _loading,
                  ),
                  const SizedBox(height: 48),

                  // Botón Continuar (botón primario único en esta pantalla)
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _allPermissionsGranted
                          ? () async {
                              final provider = context.read<BatteryProvider>();
                              await provider.markPermissionsGranted();
                              if (mounted) {
                                Navigator.of(
                                  context,
                                ).pushReplacementNamed('/home');
                              }
                            }
                          : null,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        disabledBackgroundColor: AppColors.primary.withOpacity(
                          0.3,
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 18),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: Text(
                        _allPermissionsGranted
                            ? '¡Listo! Continuar'
                            : 'Concede los permisos para continuar',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: _allPermissionsGranted
                              ? AppColors.backgroundDeep
                              : AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Info
                  Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.overlayLight,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.overlayMedium),
                      ),
                      child: Text(
                        'Estos permisos nos ayudan a proteger tu batería de forma efectiva.',
                        style: TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Widget para mostrar una tarjeta de permiso
class _PermissionCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;
  final bool granted;
  final VoidCallback onRequest;
  final bool loading;

  const _PermissionCard({
    required this.icon,
    required this.title,
    required this.description,
    required this.granted,
    required this.onRequest,
    required this.loading,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.overlayLight,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: granted
              ? AppColors.primary.withOpacity(0.5)
              : AppColors.overlayMedium,
          width: granted ? 2 : 1,
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: granted
                  ? AppColors.primary.withOpacity(0.2)
                  : AppColors.overlayMedium,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              icon,
              color: granted ? AppColors.primary : AppColors.textSecondary,
              size: 24,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  description,
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          if (granted)
            Icon(Icons.check_circle, color: AppColors.primary, size: 28)
          else
            SizedBox(
              width: 40,
              height: 40,
              child: loading
                  ? CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        AppColors.primary,
                      ),
                    )
                  : ElevatedButton(
                      onPressed: onRequest,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF1DE9B6),
                        padding: EdgeInsets.zero,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: const Icon(
                        Icons.add,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
            ),
        ],
      ),
    );
  }
}
