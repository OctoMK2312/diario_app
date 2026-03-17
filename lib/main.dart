import 'package:flutter/material.dart';
import 'package:diario_app/screens/home_screen.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:dynamic_color/dynamic_color.dart'; // Importamos el paquete

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Hive.initFlutter();
  await Hive.openBox('entries');
  runApp(const MainApp());
}

class MainApp extends StatelessWidget {
  const MainApp({super.key});

  // Color de respaldo por si el dispositivo no soporta colores dinámicos (ej. iOS o Android antiguo)
  static const Color _defaultSeedColor = Colors.blue;

  @override
  Widget build(BuildContext context) {
    return DynamicColorBuilder(
      builder: (ColorScheme? lightDynamic, ColorScheme? darkDynamic) {
        ColorScheme lightScheme;
        ColorScheme darkScheme;

        if (lightDynamic != null && darkDynamic != null) {
          // Si el sistema soporta colores dinámicos, los usamos y los "armonizamos"
          lightScheme = lightDynamic.harmonized();
          darkScheme = darkDynamic.harmonized();
        } else {
          // Si no hay colores dinámicos, creamos paletas basadas en nuestro color de respaldo
          lightScheme = ColorScheme.fromSeed(
            seedColor: _defaultSeedColor,
            brightness: Brightness.light,
          );
          darkScheme = ColorScheme.fromSeed(
            seedColor: _defaultSeedColor,
            brightness: Brightness.dark,
          );
        }

        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'Mi Diario',

          // Configuración del Tema Claro
          theme: ThemeData(
            colorScheme: lightScheme,
            useMaterial3: true, // Esto activa Material Expressive 3
          ),

          // Configuración del Tema Oscuro
          darkTheme: ThemeData(colorScheme: darkScheme, useMaterial3: true),

          // Esta línea le dice a la app que siga la configuración del sistema (claro/oscuro)
          themeMode: ThemeMode.system,

          home: const HomeScreen(),
        );
      },
    );
  }
}
