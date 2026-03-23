import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'services/appwrite_service.dart';
import 'providers/auth_provider.dart';
import 'providers/chat_provider.dart';
import 'providers/status_provider.dart';
import 'screens/splash/splash_screen.dart';
import 'screens/auth/login_screen.dart';
import 'screens/chat/chat_list_screen.dart';
import 'theme/app_theme.dart';

void main() async {
  runZonedGuarded(
    () async {
      WidgetsFlutterBinding.ensureInitialized();

      // Lock orientation to portrait
      await SystemChrome.setPreferredOrientations([
        DeviceOrientation.portraitUp,
        DeviceOrientation.portraitDown,
      ]);

      // Status bar styling
      SystemChrome.setSystemUIOverlayStyle(
        const SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.dark,
        ),
      );

      // Initialize Appwrite
      AppwriteService().init();

      runApp(const ChatVaultApp());
    },
    (error, stackTrace) {
      debugPrint('Global Error: $error');
      debugPrint('Stacktrace: $stackTrace');
    },
  );
}

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

class ChatVaultApp extends StatefulWidget {
  const ChatVaultApp({super.key});

  @override
  State<ChatVaultApp> createState() => _ChatVaultAppState();
}

class _ChatVaultAppState extends State<ChatVaultApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);

    // Safe presence update — check context is available
    final ctx = navigatorKey.currentContext;
    if (ctx == null) return;

    try {
      final authProvider = Provider.of<AuthProvider>(ctx, listen: false);
      if (!authProvider.isLoggedIn) return;

      if (state == AppLifecycleState.resumed) {
        authProvider.updatePresence(true);
      } else if (state == AppLifecycleState.paused ||
          state == AppLifecycleState.detached) {
        authProvider.updatePresence(false);
      }
    } catch (e) {
      debugPrint('Lifecycle presence update error: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => ChatProvider()),
        ChangeNotifierProvider(create: (_) => StatusProvider()),
      ],
      builder: (context, child) {
        // Initial presence update when app starts
        WidgetsBinding.instance.addPostFrameCallback((_) {
          try {
            final authProvider = Provider.of<AuthProvider>(context, listen: false);
            if (authProvider.isLoggedIn) {
              authProvider.updatePresence(true);
            }
          } catch (_) {}
        });

        return MaterialApp(
          title: 'ChatVault',
          navigatorKey: navigatorKey,
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: ThemeMode.system,
          initialRoute: '/',
          routes: {
            '/': (context) => const SplashScreen(),
            '/login': (context) => const LoginScreen(),
            '/chat': (context) => const ChatListScreen(),
          },
        );
      },
    );
  }
}
