import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'core/theme/nova_theme.dart';
import 'features/home/nova_home_page.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  runApp(const NovaRobotApp());
}

class NovaRobotApp extends StatelessWidget {
  const NovaRobotApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Nova Robot',
      debugShowCheckedModeBanner: false,
      theme: buildNovaTheme(),
      home: const NovaHomePage(),
    );
  }
}
