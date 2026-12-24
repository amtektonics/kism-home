import 'package:flutter/material.dart';

import 'screens/home_screen.dart';
import 'screens/login_screen.dart';
import 'screens/setup_screen.dart';
import 'state/app_controller.dart';

class KismApp extends StatefulWidget {
  const KismApp({super.key, this.controller});

  final AppController? controller;

  @override
  State<KismApp> createState() => _KismAppState();
}

class _KismAppState extends State<KismApp> {
  late final AppController _controller;
  late final bool _ownsController;

  @override
  void initState() {
    super.initState();
    _ownsController = widget.controller == null;
    _controller = widget.controller ?? AppController();
    _controller.start();
  }

  @override
  void dispose() {
    if (_ownsController) _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Kism Home',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF0F6E6B),
          brightness: Brightness.light,
        ),
        useMaterial3: true,
      ),
      home: ListenableBuilder(
        listenable: _controller,
        builder: (context, _) {
          if (!_controller.ready) {
            return const Scaffold(
                body: Center(child: CircularProgressIndicator()));
          }
          if (!_controller.isConfigured) {
            return SetupScreen(controller: _controller);
          }
          if (!_controller.isLoggedIn) {
            return LoginScreen(controller: _controller);
          }
          return HomeScreen(controller: _controller);
        },
      ),
    );
  }
}
