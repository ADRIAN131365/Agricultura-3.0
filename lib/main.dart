import 'package:camera/camera.dart';
import 'package:flutter/material.dart';

import 'screens/home_page.dart';
import 'utils/app_theme.dart';
import 'utils/constants.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  List<CameraDescription> cameras = const <CameraDescription>[];
  try {
    cameras = await availableCameras();
  } on CameraException {
    // La aplicación continúa disponible para análisis desde la galería.
  }

  runApp(SigatokaApp(cameras: cameras));
}

class SigatokaApp extends StatelessWidget {
  const SigatokaApp({required this.cameras, super.key});

  final List<CameraDescription> cameras;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: HomePage(cameras: cameras),
    );
  }
}
