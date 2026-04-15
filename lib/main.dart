import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'providers/auth.dart';
import 'providers/theme_provider.dart';
import 'providers/color_theme_provider.dart';
import 'providers/font_size_provider.dart';
import 'routes/routes.dart';
import 'screens/auth/splash.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await dotenv.load(fileName: ".env");
  print('API: ${dotenv.env['VITE_API_BASE_URL']}');
  
  // Initialize theme providers
  final themeProvider = ThemeProvider();
  await themeProvider.init();
  
  final colorThemeProvider = ColorThemeProvider();
  await colorThemeProvider.init();
  
  final fontSizeProvider = FontSizeProvider();
  await fontSizeProvider.init();
  
  runApp(MyApp(
    themeProvider: themeProvider,
    colorThemeProvider: colorThemeProvider,
    fontSizeProvider: fontSizeProvider,
  ));
}

class MyApp extends StatelessWidget {
  final ThemeProvider themeProvider;
  final ColorThemeProvider colorThemeProvider;
  final FontSizeProvider fontSizeProvider;
  
  const MyApp({
    Key? key,
    required this.themeProvider,
    required this.colorThemeProvider,
    required this.fontSizeProvider,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => Auth()),
        ChangeNotifierProvider.value(value: themeProvider),
        ChangeNotifierProvider.value(value: colorThemeProvider),
        ChangeNotifierProvider.value(value: fontSizeProvider),
      ],
      child: Consumer3<ThemeProvider, ColorThemeProvider, FontSizeProvider>(
        builder: (context, theme, colorTheme, fontSize, _) {
          return MaterialApp(
            title: 'ERP Tracker',
            theme: ThemeData(
              colorScheme: ColorScheme.fromSeed(
                seedColor: colorTheme.currentTheme.seedColor,
                brightness: Brightness.light,
              ),
              useMaterial3: true,
              brightness: Brightness.light,
              textTheme: TextTheme(
                displayLarge: TextStyle(fontSize: fontSize.displayLarge),
                displayMedium: TextStyle(fontSize: fontSize.displayMedium),
                displaySmall: TextStyle(fontSize: fontSize.displaySmall),
                headlineLarge: TextStyle(fontSize: fontSize.headlineLarge),
                headlineMedium: TextStyle(fontSize: fontSize.headlineMedium),
                headlineSmall: TextStyle(fontSize: fontSize.headlineSmall),
                titleLarge: TextStyle(fontSize: fontSize.titleLarge),
                titleMedium: TextStyle(fontSize: fontSize.titleMedium),
                titleSmall: TextStyle(fontSize: fontSize.titleSmall),
                bodyLarge: TextStyle(fontSize: fontSize.bodyLarge),
                bodyMedium: TextStyle(fontSize: fontSize.bodyMedium),
                bodySmall: TextStyle(fontSize: fontSize.bodySmall),
                labelLarge: TextStyle(fontSize: fontSize.labelLarge),
                labelMedium: TextStyle(fontSize: fontSize.labelMedium),
                labelSmall: TextStyle(fontSize: fontSize.labelSmall),
              ),
            ),
            darkTheme: ThemeData(
              colorScheme: ColorScheme.fromSeed(
                seedColor: colorTheme.currentTheme.seedColor,
                brightness: Brightness.dark,
              ),
              useMaterial3: true,
              brightness: Brightness.dark,
              textTheme: TextTheme(
                displayLarge: TextStyle(fontSize: fontSize.displayLarge),
                displayMedium: TextStyle(fontSize: fontSize.displayMedium),
                displaySmall: TextStyle(fontSize: fontSize.displaySmall),
                headlineLarge: TextStyle(fontSize: fontSize.headlineLarge),
                headlineMedium: TextStyle(fontSize: fontSize.headlineMedium),
                headlineSmall: TextStyle(fontSize: fontSize.headlineSmall),
                titleLarge: TextStyle(fontSize: fontSize.titleLarge),
                titleMedium: TextStyle(fontSize: fontSize.titleMedium),
                titleSmall: TextStyle(fontSize: fontSize.titleSmall),
                bodyLarge: TextStyle(fontSize: fontSize.bodyLarge),
                bodyMedium: TextStyle(fontSize: fontSize.bodyMedium),
                bodySmall: TextStyle(fontSize: fontSize.bodySmall),
                labelLarge: TextStyle(fontSize: fontSize.labelLarge),
                labelMedium: TextStyle(fontSize: fontSize.labelMedium),
                labelSmall: TextStyle(fontSize: fontSize.labelSmall),
              ),
            ),
            themeMode: theme.themeMode,
            initialRoute: Routes.splash,
            routes: Routes.getRoutes(),
          );
        },
      ),
    );
  }
}
