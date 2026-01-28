import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/battery_provider.dart';
import '../theme/app_colors.dart';

/// Widget que muestra el indicador visual de batería con animación
class BatteryIndicator extends StatefulWidget {
  const BatteryIndicator({super.key});

  @override
  State<BatteryIndicator> createState() => _BatteryIndicatorState();
}

class _BatteryIndicatorState extends State<BatteryIndicator>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<BatteryProvider>(
      builder: (context, provider, _) {
        final level = provider.batteryLevel;
        final color = provider.batteryColor;
        final isFull = level >= 100;

        return AnimatedScale(
          scale: isFull ? 1.05 : 1.0,
          duration: const Duration(milliseconds: 300),
          child: Column(
            children: [
              // Icono animado de batería con pulso al 100%
              AnimatedBuilder(
                animation: _pulseController,
                builder: (context, child) {
                  final pulseScale = isFull
                      ? 1.0 + (_pulseController.value * 0.03)
                      : 1.0;
                  return Transform.scale(
                    scale: pulseScale,
                    child: Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            color.withOpacity(isFull ? 0.4 : 0.3),
                            color.withOpacity(0.1),
                          ],
                        ),
                        boxShadow: isFull
                            ? [
                                BoxShadow(
                                  color: color.withOpacity(0.3),
                                  blurRadius: 30,
                                  spreadRadius: 5,
                                ),
                              ]
                            : null,
                      ),
                      child: Icon(
                        level >= 100
                            ? Icons.battery_full_rounded
                            : Icons.battery_charging_full_rounded,
                        size: 140, // Más grande
                        color: color,
                      ),
                    ),
                  );
                },
              ),

              const SizedBox(height: 32),

              // Porcentaje HERO (más grande)
              TweenAnimationBuilder<int>(
                tween: IntTween(begin: 0, end: level),
                duration: const Duration(milliseconds: 500),
                builder: (context, animatedLevel, _) {
                  return Text(
                    '$animatedLevel%',
                    style: TextStyle(
                      fontSize: 96, // Más grande
                      fontWeight: FontWeight.bold,
                      color: color,
                      letterSpacing: -4,
                      height: 1,
                    ),
                  );
                },
              ),

              const SizedBox(height: 12),

              // Estado de batería (jerarquía media)
              Text(
                provider.batteryStateText,
                style: TextStyle(
                  fontSize: 20,
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w400,
                  letterSpacing: 0.5,
                ),
              ),

              const SizedBox(height: 32),

              // Barra de progreso
              Container(
                width: 300,
                height: 12,
                decoration: BoxDecoration(
                  color: AppColors.overlayLight,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0.0, end: level / 100.0),
                    duration: const Duration(milliseconds: 500),
                    builder: (context, value, _) {
                      return LinearProgressIndicator(
                        value: value,
                        backgroundColor: Colors.transparent,
                        valueColor: AlwaysStoppedAnimation<Color>(color),
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
