import 'package:flutter/material.dart';

import 'screens/home_shell.dart';
import 'screens/login_screen.dart';
import 'state/app_state.dart';
import 'theme.dart';

class SarangWebApp extends StatefulWidget {
  const SarangWebApp({super.key});

  @override
  State<SarangWebApp> createState() => _SarangWebAppState();
}

class _SarangWebAppState extends State<SarangWebApp> {
  final AppState _state = AppState();

  @override
  void initState() {
    super.initState();
    _state.bootstrap();
  }

  @override
  void dispose() {
    _state.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(
      state: _state,
      child: MaterialApp(
        title: 'Sarang Semut',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(Brightness.light),
        darkTheme: buildTheme(Brightness.dark),
        themeMode: _state.themeMode,
        home: AnimatedBuilder(
          animation: _state,
          builder: (context, _) {
            if (_state.restoring) {
              return const Scaffold(body: Center(child: CircularProgressIndicator()));
            }
            return _state.signedIn ? const HomeShell() : const LoginScreen();
          },
        ),
      ),
    );
  }
}

/// Akses [AppState] dari mana pun tanpa dependency pihak ketiga.
class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child}) : super(notifier: state);

  static AppState of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope tidak ditemukan di atas widget ini.');
    return scope!.notifier!;
  }
}
