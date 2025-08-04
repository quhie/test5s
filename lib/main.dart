import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:test/screens/product_list_screen.dart';
import 'package:test/services/location_background_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Kiểm tra quyền chỉ khi không phải là web
  if (!kIsWeb) {
    await _checkPermissions();
    // Khởi tạo background service
    await LocationBackgroundService.initialize();
  }
  
  runApp(const MyApp());
}

Future<void> _checkPermissions() async {
  // Kiểm tra và yêu cầu quyền truy cập vị trí
  await Permission.location.request();
  
  // Yêu cầu quyền truy cập vị trí trong nền (chỉ cho Android 10+)
  if (await Permission.location.isGranted) {
    await Permission.locationAlways.request();
  }
  
  // Kiểm tra và yêu cầu quyền truy cập camera
  await Permission.camera.request();
  
  // Kiểm tra và yêu cầu quyền truy cập bộ nhớ (cho Android)
  await Permission.storage.request();
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Shop App',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.blue,
          primary: Colors.blue,
          secondary: Colors.orange,
        ),
        useMaterial3: true,
      ),
      home: const ProductListScreen(),
    );
  }
}
