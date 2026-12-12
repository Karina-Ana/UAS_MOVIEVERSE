import 'package:flutter/material.dart';
import 'view/app_colors.dart';
import 'view/splash.dart';
import 'viewmodel/language_store.dart';
import 'viewmodel/user_auth_store.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await UserAuthStore.instance.init();
  await LanguageStore.instance.init();
  runApp(const MovieVerseApp());
}

class MovieVerseApp extends StatefulWidget {
  const MovieVerseApp({super.key});

  @override
  State<MovieVerseApp> createState() => _MovieVerseAppState();
}

class _MovieVerseAppState extends State<MovieVerseApp> {
  @override
  void initState() {
    super.initState();
    LanguageStore.instance.addListener(_onLanguageChanged);
  }

  @override
  void dispose() {
    LanguageStore.instance.removeListener(_onLanguageChanged);
    super.dispose();
  }

  void _onLanguageChanged() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'MOVIEVERSE',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: AppColors.background,
        colorScheme: const ColorScheme.dark(
          primary: AppColors.primary,
          secondary: AppColors.secondary,
          surface: AppColors.surface,
          error: AppColors.error,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: AppColors.background,
          foregroundColor: AppColors.textPrimary,
          elevation: 0,
        ),
        navigationBarTheme: NavigationBarThemeData(
          backgroundColor: AppColors.surface,
          indicatorColor: AppColors.primary.withValues(alpha: 0.18),
          labelTextStyle: WidgetStateProperty.resolveWith<TextStyle>((states) {
            return TextStyle(
              color: states.contains(WidgetState.selected)
                  ? AppColors.primary
                  : AppColors.textSecondary,
              fontWeight: states.contains(WidgetState.selected)
                  ? FontWeight.w700
                  : FontWeight.w500,
              fontSize: 11,
            );
          }),
        ),
      ),
      home: const SplashScreen(),
    );
  }
}
