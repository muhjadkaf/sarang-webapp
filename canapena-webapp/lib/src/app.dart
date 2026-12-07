import 'package:flutter/material.dart';

import 'screens/freebuff_register_screen.dart';
import 'screens/home_shell.dart';
import 'screens/login_screen.dart';
import 'state/app_state.dart';
import 'theme.dart';

class CanapenaWebApp extends StatefulWidget {
  const CanapenaWebApp({super.key});

  @override
  State<CanapenaWebApp> createState() => _CanapenaWebAppState();
}

class _CanapenaWebAppState extends State<CanapenaWebApp> {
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
    return AnimatedBuilder(
      animation: _state,
      builder: (context, _) {
        return AppScope(
          state: _state,
          child: MaterialApp(
            title: 'Canapena',
            debugShowCheckedModeBanner: false,
            theme: buildTheme(_state.theme, Brightness.light),
            darkTheme: buildTheme(_state.theme, Brightness.dark),
            home: _state.restoring
                ? const Scaffold(body: Center(child: CircularProgressIndicator()))
                : (Uri.base.path.startsWith('/freebuff')
                    ? const FreebuffRegisterScreen()
                    : (_state.signedIn ? const HomeShell() : const LoginScreen())),
          ),
        );
      },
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