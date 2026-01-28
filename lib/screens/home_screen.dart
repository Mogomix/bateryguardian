import 'package:flutter/material.dart';
import 'package:battery_plus/battery_plus.dart';
import 'package:provider/provider.dart';
import 'package:confetti/confetti.dart';
import '../providers/battery_provider.dart';
import '../widgets/battery_indicator.dart';
import '../theme/app_colors.dart';
import 'settings_screen.dart';
import 'alarm_screen.dart';
import 'history_screen.dart';

/// Pantalla principal de la aplicación - Solo información
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;
  late ConfettiController _confettiController;
  BatteryState? _previousState;
  int? _previousLevel;
  bool _alarmScreenShown = false;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    )..repeat(reverse: true);
    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.1).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
    _confettiController = ConfettiController(
      duration: const Duration(seconds: 3),
    );

    // Listener para abrir pantalla de alarma
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkAlarmStatus();
    });
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _confettiController.dispose();
    super.dispose();
  }

  void _checkForDisconnect(BatteryProvider provider) {
    if (_previousLevel != null &&
        _previousState != null &&
        _previousLevel! >= 100 &&
        _previousState == BatteryState.charging &&
        provider.batteryState == BatteryState.discharging &&
        provider.batteryLevel >= 100) {
      _confettiController.play();
    }
    _previousLevel = provider.batteryLevel;
    _previousState = provider.batteryState;

    // Verificar si debe mostrar la alarma
    _checkAlarmStatus();
  }

  void _checkAlarmStatus() {
    final provider = Provider.of<BatteryProvider>(context, listen: false);

    if (provider.isAlarmActive && !_alarmScreenShown) {
      _alarmScreenShown = true;
      Navigator.of(context)
          .push(
            MaterialPageRoute(
              builder: (context) => const AlarmScreen(),
              fullscreenDialog: true,
            ),
          )
          .then((_) {
            _alarmScreenShown = false;
          });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundDeep,
      appBar: AppBar(
        title: const Text(
          'Battery Guardian',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 22,
            letterSpacing: 0.5,
          ),
        ),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          Consumer<BatteryProvider>(
            builder: (context, provider, _) => IconButton(
              icon: const Icon(Icons.refresh),
              onPressed: provider.refreshBattery,
              tooltip: 'Refrescar',
            ),
          ),
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const SettingsScreen()),
              );
            },
            tooltip: 'Configuración',
          ),
        ],
      ),
      body: SafeArea(
        child: Stack(
          children: [
            Consumer<BatteryProvider>(
              builder: (context, provider, _) {
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  _checkForDisconnect(provider);
                });
                return SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  child: Column(
                    children: [
                      const SizedBox(height: 24),

                      // Indicador de batería HERO (más grande, más protagonista)
                      const BatteryIndicator(),

                      const SizedBox(height: 40),

                      // Tiempo estimado restante
                      Consumer<BatteryProvider>(
                        builder: (context, provider, _) {
                          final eta = provider.estimatedTimeToFull;
                          final extraTime = provider.timeChargingAfter100;

                          // Mostrar tiempo cargando después del 100%
                          if (extraTime != null &&
                              provider.batteryLevel >= 100) {
                            final minutes = extraTime.inMinutes;
                            final hours = extraTime.inHours;
                            String timeText = hours > 0
                                ? '${hours}h ${minutes.remainder(60)}m'
                                : '${minutes}m';

                            Color alertColor = minutes < 15
                                ? AppColors.warning
                                : (minutes < 30
                                      ? Colors.deepOrange
                                      : AppColors.danger);

                            return Container(
                              margin: const EdgeInsets.symmetric(
                                horizontal: 24,
                              ),
                              padding: const EdgeInsets.all(20),
                              decoration: BoxDecoration(
                                color: alertColor.withOpacity(0.15),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: alertColor, width: 2),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.warning_amber_rounded,
                                    color: alertColor,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Cargando de más',
                                          style: TextStyle(
                                            color: alertColor,
                                            fontSize: 16,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          timeText,
                                          style: TextStyle(
                                            color: alertColor.withOpacity(0.8),
                                            fontSize: 14,
                                            fontWeight: FontWeight.w400,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }

                          // Mostrar tiempo estimado si está cargando y < 100%
                          if (eta == null || provider.batteryLevel >= 100) {
                            return const SizedBox.shrink();
                          }
                          String etaText;
                          if (eta == Duration.zero) {
                            etaText = 'Casi completo';
                          } else {
                            final h = eta.inHours;
                            final m = eta.inMinutes.remainder(60);
                            etaText = h > 0
                                ? 'Tiempo estimado a 100%: ${h}h ${m}m'
                                : 'Tiempo estimado a 100%: ${m} min';
                          }
                          return Container(
                            margin: const EdgeInsets.symmetric(horizontal: 24),
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              color: AppColors.overlayLight,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: AppColors.overlayMedium,
                              ),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.schedule,
                                  color: AppColors.textSecondary,
                                  size: 24,
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: Text(
                                    etaText,
                                    style: TextStyle(
                                      color: AppColors.textSecondary,
                                      fontSize: 15,
                                      fontWeight: FontWeight.w400,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),

                      const SizedBox(height: 24),

                      // Alerta cuando está al 100%
                      if (provider.batteryLevel >= 100 &&
                          (provider.batteryState == BatteryState.charging ||
                              provider.batteryState == BatteryState.full))
                        ScaleTransition(
                          scale: _pulseAnimation,
                          child: Container(
                            margin: const EdgeInsets.symmetric(horizontal: 24),
                            padding: const EdgeInsets.all(24),
                            decoration: BoxDecoration(
                              color: AppColors.primary.withOpacity(0.15),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: AppColors.primary,
                                width: 2,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: AppColors.shadowPrimary,
                                  blurRadius: 20,
                                  spreadRadius: 2,
                                ),
                              ],
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.power_off,
                                  color: AppColors.primary,
                                  size: 32,
                                ),
                                const SizedBox(width: 20),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        '¡Todo listo!',
                                        style: TextStyle(
                                          color: AppColors.textPrimary,
                                          fontSize: 20,
                                          fontWeight: FontWeight.bold,
                                          letterSpacing: 0.3,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        'Puedes desconectar',
                                        style: TextStyle(
                                          color: AppColors.primary,
                                          fontSize: 16,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        provider.customMessage,
                                        style: TextStyle(
                                          color: AppColors.textSecondary,
                                          fontSize: 13,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),

                      // Banner de agradecimiento cuando se desconecta al 100%
                      if (provider.batteryLevel >= 100 &&
                          provider.batteryState == BatteryState.discharging)
                        Container(
                          margin: const EdgeInsets.symmetric(horizontal: 24),
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: AppColors.success.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: AppColors.success,
                              width: 1.5,
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.check_circle_outline,
                                color: AppColors.success,
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Text(
                                  '¡Gracias por cuidar tu batería!',
                                  style: TextStyle(
                                    color: AppColors.success,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),

                      const SizedBox(height: 32),

                      // Información adicional
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        child: Card(
                          color: AppColors.overlayLight,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              children: [
                                _InfoRow(
                                  icon: Icons.info_outline,
                                  title: 'Monitoreo Activo',
                                  value: provider.isMonitoring ? 'Sí' : 'No',
                                  valueColor: provider.isMonitoring
                                      ? AppColors.success
                                      : AppColors.danger,
                                ),
                                Divider(
                                  color: AppColors.overlayMedium,
                                  height: 32,
                                ),
                                _InfoRow(
                                  icon: Icons.battery_charging_full,
                                  title: 'Estado',
                                  value: provider.batteryStateText,
                                  valueColor: AppColors.textSecondary,
                                ),
                                Divider(
                                  color: AppColors.overlayMedium,
                                  height: 32,
                                ),
                                _InfoRow(
                                  icon: Icons.alarm,
                                  title: 'Alarma',
                                  value: provider.alarmEnabled
                                      ? 'Activada'
                                      : 'Desactivada',
                                  valueColor: provider.alarmEnabled
                                      ? AppColors.success
                                      : Colors.grey,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 32),

                      // Botón de historial (secundario)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        child: OutlinedButton.icon(
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => const HistoryScreen(),
                              ),
                            );
                          },
                          icon: Icon(
                            Icons.history,
                            color: AppColors.textSecondary,
                          ),
                          label: Text(
                            'Ver Historial de Cargas',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w500,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          style: OutlinedButton.styleFrom(
                            side: BorderSide(color: AppColors.overlayMedium),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 32,
                              vertical: 18,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 16),

                      // Botón para ver uso de batería del sistema
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        child: OutlinedButton.icon(
                          onPressed: () {
                            provider.openBatteryUsageSettings();
                          },
                          icon: Icon(
                            Icons.battery_alert,
                            color: AppColors.textSecondary,
                          ),
                          label: Text(
                            'Ver Uso de Batería',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w500,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          style: OutlinedButton.styleFrom(
                            side: BorderSide(color: AppColors.overlayMedium),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 32,
                              vertical: 18,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 32),
                    ],
                  ),
                );
              },
            ),
            // Confetti overlay
            Align(
              alignment: Alignment.topCenter,
              child: ConfettiWidget(
                confettiController: _confettiController,
                blastDirectionality: BlastDirectionality.explosive,
                shouldLoop: false,
                colors: const [
                  Colors.green,
                  Colors.lightGreenAccent,
                  Colors.yellow,
                  Colors.orange,
                ],
                numberOfParticles: 30,
                maxBlastForce: 20,
                minBlastForce: 8,
                emissionFrequency: 0.05,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Widget para mostrar una fila de información
class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;
  final Color? valueColor;

  const _InfoRow({
    required this.icon,
    required this.title,
    required this.value,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: AppColors.textTertiary, size: 22),
        const SizedBox(width: 16),
        Text(
          title,
          style: TextStyle(
            color: AppColors.textSecondary,
            fontSize: 15,
            fontWeight: FontWeight.w400,
          ),
        ),
        const Spacer(),
        Text(
          value,
          style: TextStyle(
            color: valueColor ?? AppColors.textPrimary,
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
