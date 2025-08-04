import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:workmanager/workmanager.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../models/location_info.dart';
import 'dart:isolate';
import 'dart:ui';
import 'dart:io' show Platform;
  
// Định nghĩa các task name
const String locationTaskName = 'locationBackgroundTask';
const String locationPeriodicTaskName = 'locationPeriodicTask';

// Khởi tạo FlutterLocalNotificationsPlugin
FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
    FlutterLocalNotificationsPlugin();

// Hàm callback cho background task
@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    try {
      // Kiểm tra nếu dịch vụ vị trí được bật
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        _showToastInBackground('Dịch vụ vị trí đang tắt');
        return Future.value(false);
      }

      // Kiểm tra quyền truy cập vị trí
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        _showToastInBackground('Không có quyền truy cập vị trí');
        return Future.value(false);
      }

      // Lấy vị trí hiện tại
      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      // Tạo đối tượng LocationInfo
      LocationInfo locationInfo = LocationInfo(
        latitude: position.latitude,
        longitude: position.longitude,
        timestamp: DateTime.now(),
      );

      // Hiển thị thông báo
      await _showNotification(
        'Vị trí hiện tại',
        'Vĩ độ: ${position.latitude}, Kinh độ: ${position.longitude}',
      );

      _showToastInBackground('Đã lấy vị trí thành công');
      return Future.value(true);
    } catch (e) {
      _showToastInBackground('Lỗi: $e');
      return Future.value(false);
    }
  });
}

// Hàm hiển thị toast trong background
void _showToastInBackground(String message) {
  final SendPort? sendPort = IsolateNameServer.lookupPortByName('location_service_port');
  if (sendPort != null) {
    sendPort.send(message);
  }
}

// Hàm hiển thị thông báo
Future<void> _showNotification(String title, String body) async {
  const AndroidNotificationDetails androidPlatformChannelSpecifics =
      AndroidNotificationDetails(
    'location_channel',
    'Location Updates',
    channelDescription: 'Thông báo cập nhật vị trí',
    importance: Importance.high,
    priority: Priority.high,
  );
  
  const NotificationDetails platformChannelSpecifics =
      NotificationDetails(android: androidPlatformChannelSpecifics);
  
  await flutterLocalNotificationsPlugin.show(
    0,
    title,
    body,
    platformChannelSpecifics,
  );
}

class LocationBackgroundService {
  // Port để giao tiếp giữa isolate
  static ReceivePort? _receivePort;

  // Khởi tạo service
  static Future<void> initialize() async {
    // Khởi tạo workmanager
    await Workmanager().initialize(
      callbackDispatcher,
      isInDebugMode: kDebugMode,
    );

    // Khởi tạo notifications
    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    
    // Add iOS initialization settings
    const DarwinInitializationSettings initializationSettingsIOS =
        DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );
    
    const InitializationSettings initializationSettings = InitializationSettings(
      android: initializationSettingsAndroid,
      iOS: initializationSettingsIOS,
    );
    
    await flutterLocalNotificationsPlugin.initialize(initializationSettings);

    // Thiết lập port để nhận thông báo từ background
    _receivePort = ReceivePort();
    IsolateNameServer.registerPortWithName(
      _receivePort!.sendPort,
      'location_service_port',
    );

    _receivePort!.listen((message) {
      if (message is String) {
        Fluttertoast.showToast(
          msg: message,
          toastLength: Toast.LENGTH_SHORT,
          gravity: ToastGravity.BOTTOM,
          backgroundColor: message.contains('thành công') ? Colors.green : Colors.red,
          textColor: Colors.white,
        );
      }
    });
  }

  // Bắt đầu service
  static Future<void> startLocationService() async {
    // Hủy tất cả các task hiện tại
    await Workmanager().cancelAll();

    // Periodic tasks only work on Android
    if (Platform.isAndroid) {
      // Đăng ký task định kỳ (chạy mỗi 15 phút - giới hạn tối thiểu của Android)
      await Workmanager().registerPeriodicTask(
        locationPeriodicTaskName,
        locationTaskName,
        frequency: const Duration(minutes: 15),
        constraints: Constraints(
          networkType: NetworkType.connected,
        ),
        existingWorkPolicy: ExistingWorkPolicy.replace,
      );
    }

    // One-off tasks work on both platforms
    await Workmanager().registerOneOffTask(
      'initialLocationTask',
      locationTaskName,
      initialDelay: const Duration(seconds: 5),
    );

    Fluttertoast.showToast(
      msg: 'Đã bắt đầu dịch vụ vị trí trong nền',
      toastLength: Toast.LENGTH_SHORT,
      gravity: ToastGravity.BOTTOM,
      backgroundColor: Colors.green,
      textColor: Colors.white,
    );
  }

  // Dừng service
  static Future<void> stopLocationService() async {
    await Workmanager().cancelAll();

    Fluttertoast.showToast(
      msg: 'Đã dừng dịch vụ vị trí trong nền',
      toastLength: Toast.LENGTH_SHORT,
      gravity: ToastGravity.BOTTOM,
      backgroundColor: Colors.orange,
      textColor: Colors.white,
    );
  }

  // Giải phóng tài nguyên
  static void dispose() {
    if (_receivePort != null) {
      _receivePort!.close();
      IsolateNameServer.removePortNameMapping('location_service_port');
    }
  }
}