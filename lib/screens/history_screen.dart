import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import '../providers/battery_provider.dart';
import '../models/charge_session.dart';
import '../theme/app_colors.dart';

/// Pantalla de historial de cargas
class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<BatteryProvider>();
    final sessions = provider.chargeSessions;
    final stats = provider.chargeStatistics;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Historial de Cargas'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          if (sessions.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.ios_share),
              onPressed: () => _exportMenu(context, sessions),
              tooltip: 'Exportar',
            ),
          if (sessions.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.delete_sweep),
              onPressed: () => _showClearDialog(context, provider),
              tooltip: 'Limpiar historial',
            ),
        ],
      ),
      body: sessions.isEmpty
          ? _buildEmptyState()
          : Column(
              children: [
                _buildStatistics(context, stats),
                const SizedBox(height: 16),
                Expanded(child: _buildSessionsList(sessions)),
              ],
            ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.history, size: 100, color: AppColors.textTertiary),
          const SizedBox(height: 24),
          Text(
            'No hay cargas registradas',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Las cargas se registrarán automáticamente',
            style: TextStyle(fontSize: 14, color: AppColors.textTertiary),
          ),
        ],
      ),
    );
  }

  Widget _buildStatistics(BuildContext context, Map<String, dynamic> stats) {
    return Container(
      margin: const EdgeInsets.all(20),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.overlayLight,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.overlayMedium),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.bar_chart, color: AppColors.textSecondary, size: 24),
              const SizedBox(width: 12),
              Text(
                'Estadísticas',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: _buildStatCard(
                  context,
                  'Total de cargas',
                  '${stats['totalSessions']}',
                  Icons.battery_charging_full,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildStatCard(
                  context,
                  'Promedio',
                  '${(stats['averageCharge'] as double).toStringAsFixed(0)}%',
                  Icons.percent,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _buildStatCard(
                  context,
                  'Duración promedio',
                  _formatDuration(stats['averageDuration'] as Duration),
                  Icons.timer,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildStatCard(
                  context,
                  'Tiempo total',
                  _formatDuration(stats['totalChargeTime'] as Duration),
                  Icons.access_time,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(
    BuildContext context,
    String label,
    String value,
    IconData icon,
  ) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.overlayMedium,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Icon(icon, color: AppColors.primary, size: 28),
          const SizedBox(height: 12),
          Text(
            value,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }

  Widget _buildSessionsList(List<ChargeSession> sessions) {
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      itemCount: sessions.length,
      itemBuilder: (context, index) {
        final session = sessions[index];
        return _buildSessionCard(context, session);
      },
    );
  }

  Widget _buildSessionCard(BuildContext context, ChargeSession session) {
    return Card(
      elevation: 2,
      color: AppColors.backgroundLight,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.calendar_today,
                      size: 16,
                      color: Colors.white.withOpacity(0.7),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      session.formattedDate,
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.white.withOpacity(0.9),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Theme.of(
                      context,
                    ).colorScheme.primary.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '+${session.chargedPercentage}%',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _buildSessionInfo(
                    context,
                    'Inicio',
                    '${session.startLevel}%',
                    Icons.battery_0_bar,
                  ),
                ),
                Icon(Icons.arrow_forward, color: Colors.white.withOpacity(0.5)),
                Expanded(
                  child: _buildSessionInfo(
                    context,
                    'Final',
                    '${session.endLevel}%',
                    Icons.battery_full,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(
                  Icons.access_time,
                  size: 16,
                  color: Colors.white.withOpacity(0.7),
                ),
                const SizedBox(width: 8),
                Text(
                  'Duración: ${session.formattedDuration}',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.white.withOpacity(0.7),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSessionInfo(
    BuildContext context,
    String label,
    String value,
    IconData icon,
  ) {
    return Column(
      children: [
        Icon(icon, color: Colors.white.withOpacity(0.7)),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        Text(
          label,
          style: TextStyle(fontSize: 12, color: Colors.white.withOpacity(0.6)),
        ),
      ],
    );
  }

  String _formatDuration(Duration duration) {
    if (duration.inHours > 0) {
      return '${duration.inHours}h ${duration.inMinutes % 60}min';
    }
    return '${duration.inMinutes}min';
  }

  void _exportMenu(BuildContext context, List<ChargeSession> sessions) {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.code),
              title: const Text('Exportar como JSON'),
              onTap: () {
                final json = _sessionsToJson(sessions);
                Share.share(json, subject: 'Historial de cargas (JSON)');
                Navigator.pop(ctx);
              },
            ),
            ListTile(
              leading: const Icon(Icons.table_chart_outlined),
              title: const Text('Exportar como CSV'),
              onTap: () {
                final csv = _sessionsToCsv(sessions);
                Share.share(csv, subject: 'Historial de cargas (CSV)');
                Navigator.pop(ctx);
              },
            ),
            const SizedBox(height: 8),
            ListTile(
              leading: const Icon(Icons.save_alt),
              title: const Text('Guardar JSON en Descargas'),
              onTap: () async {
                final ok = await _saveToDownloads(
                  'battery_history.json',
                  _sessionsToJson(sessions),
                );
                Navigator.pop(ctx);
                _showSavedSnack(context, ok);
              },
            ),
            ListTile(
              leading: const Icon(Icons.save_alt),
              title: const Text('Guardar CSV en Descargas'),
              onTap: () async {
                final ok = await _saveToDownloads(
                  'battery_history.csv',
                  _sessionsToCsv(sessions),
                );
                Navigator.pop(ctx);
                _showSavedSnack(context, ok);
              },
            ),
          ],
        ),
      ),
    );
  }

  String _sessionsToJson(List<ChargeSession> sessions) {
    final list = sessions
        .map(
          (s) => {
            'date': s.formattedDate,
            'startLevel': s.startLevel,
            'endLevel': s.endLevel,
            'chargedPercentage': s.chargedPercentage,
            'duration': s.formattedDuration,
          },
        )
        .toList();
    return const JsonEncoder.withIndent('  ').convert(list);
  }

  String _sessionsToCsv(List<ChargeSession> sessions) {
    final buffer = StringBuffer();
    buffer.writeln('date,startLevel,endLevel,chargedPercentage,duration');
    for (final s in sessions) {
      buffer.writeln(
        '${s.formattedDate},${s.startLevel},${s.endLevel},${s.chargedPercentage},${s.formattedDuration}',
      );
    }
    return buffer.toString();
  }

  Future<bool> _saveToDownloads(String fileName, String content) async {
    try {
      Directory? dir = await getDownloadsDirectory();
      dir ??= await getExternalStorageDirectory();
      if (dir == null) return false;
      final file = File('${dir.path}/$fileName');
      await file.writeAsString(content);
      return true;
    } catch (_) {
      return false;
    }
  }

  void _showSavedSnack(BuildContext context, bool ok) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Archivo guardado en Descargas/Almacenamiento'
              : 'No se pudo guardar el archivo',
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _showClearDialog(BuildContext context, BatteryProvider provider) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Limpiar historial'),
        content: const Text(
          '¿Estás seguro de que quieres eliminar todo el historial de cargas?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () {
              provider.clearHistory();
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Historial eliminado'),
                  duration: Duration(seconds: 2),
                ),
              );
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
  }
}
