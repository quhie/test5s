import 'package:device_info_plus/device_info_plus.dart';
import 'package:battery_plus/battery_plus.dart';
import 'package:disk_space/disk_space.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:uuid/uuid.dart';
import 'dart:io' show Platform;
import 'device_database_helper.dart';

class DeviceInfoService {
  final DeviceInfoPlugin _deviceInfoPlugin = DeviceInfoPlugin();
  final Battery _battery = Battery();
  final Connectivity _connectivity = Connectivity();
  final DeviceDatabaseHelper _databaseHelper = DeviceDatabaseHelper();
  final Uuid _uuid = Uuid();

  // Kiểm tra và yêu cầu tất cả các quyền cần thiết
  Future<Map<Permission, PermissionStatus>> requestPermissions() async {
    if (kIsWeb) {
      // Web không cần yêu cầu quyền theo cách tương tự
      return {};
    }

    Map<Permission, PermissionStatus> statuses = {};
    
    // Danh sách các quyền cần thiết
    List<Permission> permissions = [
      Permission.location,
      Permission.camera,
      Permission.storage,
    ];

    // Yêu cầu từng quyền
    for (var permission in permissions) {
      statuses[permission] = await permission.request();
    }

    return statuses;
  }

  // Kiểm tra trạng thái GPS
  Future<bool> isLocationServiceEnabled() async {
    if (kIsWeb) {
      // Web không hỗ trợ kiểm tra dịch vụ vị trí theo cách tương tự
      return false;
    }
    return await Geolocator.isLocationServiceEnabled();
  }

  // Kiểm tra trạng thái Bluetooth
  Future<bool> isBluetoothEnabled() async {
    // Đây là một cách đơn giản để kiểm tra, trong thực tế bạn có thể cần thư viện bluetooth_plus
    // Hiện tại chúng ta sẽ trả về giá trị mặc định
    return false;
  }

  // Kiểm tra trạng thái WiFi
  Future<bool> isWifiEnabled() async {
    if (kIsWeb) {
      return false;
    }
    
    var connectivityResult = await _connectivity.checkConnectivity();
    return connectivityResult == ConnectivityResult.wifi;
  }

  // Lấy mức pin hiện tại
  Future<double> getBatteryLevel() async {
    if (kIsWeb) {
      return 100.0; // Giá trị mặc định cho web
    }
    
    try {
      final batteryLevel = await _battery.batteryLevel;
      return batteryLevel.toDouble();
    } catch (e) {
      print('Error getting battery level: $e');
      return 100.0; // Return a default value when battery info is unavailable
    }
  }

  // Lấy dung lượng bộ nhớ trống
  Future<double> getFreeDiskSpace() async {
    if (kIsWeb) {
      return 0.0; // Giá trị mặc định cho web
    }
    
    try {
      final freeDiskSpace = await DiskSpace.getFreeDiskSpace;
      return freeDiskSpace ?? 0.0;
    } catch (e) {
      print('Error getting free disk space: $e');
      return 0.0;
    }
  }

  // Lấy thông tin thiết bị
  Future<DeviceInfo> getDeviceInfo() async {
    String deviceId = '';
    String deviceName = '';
    String deviceModel = '';
    
    if (kIsWeb) {
      final webInfo = await _deviceInfoPlugin.webBrowserInfo;
      deviceId = _uuid.v4(); // Tạo ID ngẫu nhiên cho web
      deviceName = webInfo.browserName.name;
      deviceModel = webInfo.platform ?? 'Unknown';
    } else if (Platform.isAndroid) {
      final androidInfo = await _deviceInfoPlugin.androidInfo;
      deviceId = androidInfo.id;
      deviceName = androidInfo.device;
      deviceModel = androidInfo.model;
    } else if (Platform.isIOS) {
      final iosInfo = await _deviceInfoPlugin.iosInfo;
      deviceId = iosInfo.identifierForVendor ?? _uuid.v4();
      deviceName = iosInfo.name;
      deviceModel = iosInfo.model;
    } else {
      deviceId = _uuid.v4();
      deviceName = 'Unknown';
      deviceModel = 'Unknown';
    }

    final batteryLevel = await getBatteryLevel();
    final freeStorage = await getFreeDiskSpace();
    final isBluetoothOn = await isBluetoothEnabled();
    final isWifiOn = await isWifiEnabled();
    final isGpsOn = await isLocationServiceEnabled();

    return DeviceInfo(
      deviceId: deviceId,
      deviceName: deviceName,
      deviceModel: deviceModel,
      batteryLevel: batteryLevel,
      freeStorage: freeStorage,
      isBluetoothOn: isBluetoothOn,
      isWifiOn: isWifiOn,
      isGpsOn: isGpsOn,
      timestamp: DateTime.now(),
    );
  }

  // Lưu thông tin thiết bị vào cơ sở dữ liệu
  Future<int> saveCurrentDeviceInfo() async {
    final deviceInfo = await getDeviceInfo();
    return await _databaseHelper.saveDeviceInfo(deviceInfo);
  }

  // Lấy lịch sử thông tin thiết bị
  Future<List<DeviceInfo>> getDeviceInfoHistory() async {
    return await _databaseHelper.getDeviceInfoHistory();
  }

  // Lấy thông tin thiết bị mới nhất
  Future<DeviceInfo?> getLatestDeviceInfo() async {
    return await _databaseHelper.getLatestDeviceInfo();
  }

  // Xóa lịch sử thông tin thiết bị
  Future<int> clearDeviceInfoHistory() async {
    return await _databaseHelper.clearDeviceInfoHistory();
  }
}