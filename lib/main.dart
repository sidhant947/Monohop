import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'screens/game_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  runApp(const MonohopApp());
}

class MonohopApp extends StatelessWidget {
  const MonohopApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Monohop',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
      ),
      home: const GameScreen(),
    );
  }
}
