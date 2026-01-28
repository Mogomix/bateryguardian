import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:provider/provider.dart';
import 'providers/battery_provider.dart';
import 'navigation/route_observer.dart';
import 'theme/app_colors.dart';
import 'screens/home_screen.dart';
import 'screens/onboarding_screen.dart';
import 'screens/permissions_screen.dart';

/// Punto de entrada de la aplicación
void main() async {
  // Asegurar que los bindings estén inicializados antes de usar plugins
  WidgetsFlutterBinding.ensureInitialized();

  // Configurar orientación de pantalla (solo vertical)
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  final prefs = await SharedPreferences.getInstance();
  final seenOnboarding = prefs.getBool('onboarding_seen') ?? false;
  final seenPermissions = prefs.getBool('permissions_granted') ?? false;

  // Verificar si se conectó el cargador mientras la app no estaba abierta
  final chargerConnected = prefs.getBool('charger_connected') ?? false;
  if (chargerConnected) {
    // Limpiar el flag para la próxima vez
    prefs.setBool('charger_connected', false);
  }

  String initialRoute;
  if (!seenOnboarding) {
    initialRoute = '/onboarding';
  } else if (!seenPermissions) {
    initialRoute = '/permissions';
  } else {
    initialRoute = '/home';
  }

  // Solo activar monitoreo si el usuario YA completó setup
  final shouldStartMonitoring =
      chargerConnected && seenOnboarding && seenPermissions;

  runApp(
    MyApp(initialRoute: initialRoute, chargerConnected: shouldStartMonitoring),
  );
}

/// Widget raíz de la aplicación
class MyApp extends StatelessWidget {
  final String initialRoute;
  final bool chargerConnected;
  const MyApp({
    super.key,
    required this.initialRoute,
    this.chargerConnected = false,
  });

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) =>
          BatteryProvider()..initialize(forceStart: chargerConnected),
      child: MaterialApp(
        title: 'Battery Guardian',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          primaryColor: AppColors.primary,
          colorScheme: ColorScheme.fromSeed(
            seedColor: AppColors.primary,
            brightness: Brightness.dark,
            surface: AppColors.backgroundMedium,
            background: AppColors.backgroundDeep,
          ),
          scaffoldBackgroundColor: AppColors.backgroundDeep,
          useMaterial3: true,
          fontFamily: 'Roboto',

          // AppBar personalizado
          appBarTheme: const AppBarTheme(
            centerTitle: true,
            elevation: 0,
            backgroundColor: Colors.transparent,
            foregroundColor: AppColors.textPrimary,
          ),

          // Card personalizado
          cardTheme: CardThemeData(
            elevation: 4,
            color: AppColors.backgroundLight,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),

          // Text Theme
          textTheme: const TextTheme(
            titleLarge: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
            titleMedium: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
            bodyLarge: TextStyle(fontSize: 16, color: AppColors.textSecondary),
            bodyMedium: TextStyle(fontSize: 14, color: AppColors.textSecondary),
          ),
        ),
        routes: {
          '/home': (_) => const HomeScreen(),
          '/onboarding': (_) => const OnboardingScreen(),
          '/permissions': (_) => const PermissionsScreen(),
        },
        navigatorObservers: [appRouteObserver],
        initialRoute: initialRoute,
      ),
    );
  }
}
