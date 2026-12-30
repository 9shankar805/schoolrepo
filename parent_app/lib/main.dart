import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'package:parent_app/screens/main_shell.dart';
import 'package:parent_app/screens/login_screen.dart';
import 'package:provider/provider.dart';
import 'theme/app_theme.dart';
import 'config/school_config.dart';
import 'providers/theme_provider.dart';
import 'providers/api_provider.dart';
import 'services/api_service.dart';
import 'services/fcm_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    await FcmService.init();
  } catch (e) {
    debugPrint('Firebase init skipped/failed: $e');
  }
  await ApiService.init();
  await FcmService.syncToken();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  runApp(const ParentsApp());
}

class ParentsApp extends StatefulWidget {
  const ParentsApp({super.key});

  static ParentsAppState? of(BuildContext context) =>
      context.findAncestorStateOfType<ParentsAppState>();

  @override
  State<ParentsApp> createState() => ParentsAppState();
}

class ParentsAppState extends State<ParentsApp> {
  final ThemeProvider _themeProvider = ThemeProvider();

  ThemeProvider get themeProvider => _themeProvider;

  @override
  void initState() {
    super.initState();
    _themeProvider.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _themeProvider.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: _themeProvider),
        ChangeNotifierProvider(create: (_) => ApiProvider()),
      ],
      child: MaterialApp(
        title: SchoolConfig.appName,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        themeMode: _themeProvider.themeMode,
        home: (ApiService.token != null && ApiService.token!.isNotEmpty)
            ? const MainShell()
            : const LoginScreen(),
      ),
    );
  }
}
