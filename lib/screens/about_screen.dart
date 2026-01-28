import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import '../theme/app_colors.dart';
import 'package:url_launcher/url_launcher.dart';

class AboutScreen extends StatefulWidget {
  const AboutScreen({super.key});

  @override
  State<AboutScreen> createState() => _AboutScreenState();
}

class _AboutScreenState extends State<AboutScreen> {
  String _appName = 'Battery Guardian';
  String _version = '';
  String _buildNumber = '';

  @override
  void initState() {
    super.initState();
    _loadPackageInfo();
  }

  Future<void> _loadPackageInfo() async {
    final info = await PackageInfo.fromPlatform();
    setState(() {
      _appName = info.appName.isNotEmpty ? info.appName : _appName;
      _version = info.version;
      _buildNumber = info.buildNumber;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Sobre la app'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20.0),
        children: [
          // Encabezado con icono y nombre
          Card(
            elevation: 2,
            color: AppColors.backgroundLight,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Row(
                children: [
                  const CircleAvatar(
                    radius: 28,
                    backgroundImage: AssetImage('assets/icon/app_icon.png'),
                    backgroundColor: Colors.transparent,
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _appName,
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Versión ${_version.isEmpty ? '1.0.0' : _version} (${_buildNumber.isEmpty ? '1' : _buildNumber})',
                          style: TextStyle(
                            fontSize: 14,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          // Descripción
          Card(
            elevation: 2,
            color: AppColors.backgroundLight,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Text(
                'Battery Guardian es un monitor inteligente de batería que te recuerda desconectar el cargador al llegar al 100%, ayudando a prolongar la vida útil. Incluye notificaciones personalizables, recordatorios periódicos y un historial de cargas.',
                style: TextStyle(
                  fontSize: 16,
                  height: 1.6,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
          ),

          const SizedBox(height: 16),

          // Autoría
          Card(
            elevation: 2,
            color: AppColors.backgroundLight,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 20,
                vertical: 8,
              ),
              leading: Icon(
                Icons.person_outline,
                color: AppColors.textSecondary,
              ),
              title: Text(
                'Creado por',
                style: TextStyle(color: AppColors.textPrimary),
              ),
              subtitle: Text(
                'Victor de Moya',
                style: TextStyle(color: AppColors.textSecondary),
              ),
            ),
          ),

          const SizedBox(height: 16),

          // Sección de enlaces (placeholders profesionales)
          Card(
            elevation: 2,
            color: AppColors.backgroundLight,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.privacy_tip_outlined),
                  title: const Text('Política de privacidad'),
                  subtitle: const Text('Consulta cómo protegemos tus datos'),
                  onTap: () =>
                      _openUrl(Uri.parse('https://example.com/privacy')),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.support_agent_outlined),
                  title: const Text('Soporte'),
                  subtitle: const Text('¿Necesitas ayuda? Contáctanos'),
                  onTap: () => _openUrl(Uri.parse('mailto:vedem9@gmail.com')),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.star_rate_outlined),
                  title: const Text('Calificar la app'),
                  subtitle: const Text('Abre la tienda para dejar tu opinión'),
                  onTap: () => _openUrl(
                    Uri.parse(
                      'https://play.google.com/store/apps/details?id=com.batterymonitor.battery_guardian',
                    ),
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.public_outlined),
                  title: const Text('Portafolio'),
                  subtitle: const Text('Conoce más sobre el autor'),
                  onTap: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Añade la URL de tu portafolio'),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openUrl(Uri uri) async {
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('No se pudo abrir: ${uri.toString()}')),
      );
    }
  }
}
