import 'package:flutter/material.dart';

import 'app/di/app_dependencies.dart';
import 'app/shell/home_shell_page.dart';
import 'core/theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final dependencies = await AppDependencies.bootstrap();
  runApp(TradeApp(dependencies: dependencies));
}

/// Root application widget configured with Material 3 dark financial theme.
class TradeApp extends StatefulWidget {
  const TradeApp({super.key, required this.dependencies});

  final AppDependencies dependencies;

  @override
  State<TradeApp> createState() => _TradeAppState();
}

class _TradeAppState extends State<TradeApp> {
  @override
  void dispose() {
    widget.dependencies.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Trade App 021',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      home: HomeShellPage(dependencies: widget.dependencies),
    );
  }
}
