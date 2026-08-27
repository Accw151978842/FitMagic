import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'state/app_state.dart';
import 'theme/app_theme.dart';
import 'screens/shell_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final appState = AppState();
  appState.init();
  runApp(
    ChangeNotifierProvider.value(value: appState, child: const FitMagicApp()),
  );
}

class FitMagicApp extends StatefulWidget {
  const FitMagicApp({super.key});

  @override
  State<FitMagicApp> createState() => _FitMagicAppState();
}

class _FitMagicAppState extends State<FitMagicApp> {
  bool _isDark = false;

  void _toggleTheme() => setState(() => _isDark = !_isDark);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'FitMagic 虛擬試裝',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(Brightness.light),
      darkTheme: buildAppTheme(Brightness.dark),
      themeMode: _isDark ? ThemeMode.dark : ThemeMode.light,
      home: ShellScreen(isDark: _isDark, onThemeToggle: _toggleTheme),
      builder: (context, child) {
        // 喺闊螢幕（desktop 瀏覽器預覽）將內容限制喺手機寬度，仲原生手機上唔受影響。
        final width = MediaQuery.of(context).size.width;
        if (width <= 560 || child == null) return child ?? const SizedBox();
        return ColoredBox(
          color: const Color(0xFF0E0B10),
          child: Center(
            child: Container(
              width: 430,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(36),
                boxShadow: const [BoxShadow(color: Colors.black54, blurRadius: 60, spreadRadius: 6)],
              ),
              child: MediaQuery(
                data: MediaQuery.of(context).copyWith(size: const Size(430, 932)),
                child: SizedBox(height: 932, child: child),
              ),
            ),
          ),
        );
      },
    );
  }
}
