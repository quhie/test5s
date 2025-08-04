import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;

class DeviceInfo {
  final String deviceId;
  final String deviceName;
  final String deviceModel;
  final double batteryLevel;
  final double freeStorage;
  final bool isBluetoothOn;
  final bool isWifiOn;
  final bool isGpsOn;
  final DateTime timestamp;

  DeviceInfo({
    required this.deviceId,
    required this.deviceName,
    required this.deviceModel,
    required this.batteryLevel,
    required this.freeStorage,
    required this.isBluetoothOn,
    required this.isWifiOn,
    required this.isGpsOn,
    required this.timestamp,
  });

  Map<String, dynamic> toMap() {
    return {
      'deviceId': deviceId,
      'deviceName': deviceName,
      'deviceModel': deviceModel,
      'batteryLevel': batteryLevel,
      'freeStorage': freeStorage,
      'isBluetoothOn': isBluetoothOn ? 1 : 0,
      'isWifiOn': isWifiOn ? 1 : 0,
      'isGpsOn': isGpsOn ? 1 : 0,
      'timestamp': timestamp.toIso8601String(),
    };
  }

  factory DeviceInfo.fromMap(Map<String, dynamic> map) {
    return DeviceInfo(
      deviceId: map['deviceId'],
      deviceName: map['deviceName'],
      deviceModel: map['deviceModel'],
      batteryLevel: map['batteryLevel'],
      freeStorage: map['freeStorage'],
      isBluetoothOn: map['isBluetoothOn'] == 1,
      isWifiOn: map['isWifiOn'] == 1,
      isGpsOn: map['isGpsOn'] == 1,
      timestamp: DateTime.parse(map['timestamp']),
    );
  }
}

// Thêm class LocationInfo
class LocationInfo {
  final double latitude;
  final double longitude;
  final DateTime timestamp;

  LocationInfo({
    required this.latitude,
    required this.longitude,
    required this.timestamp,
  });

  Map<String, dynamic> toMap() {
    return {
      'latitude': latitude,
      'longitude': longitude,
      'timestamp': timestamp.toIso8601String(),
    };
  }

  factory LocationInfo.fromMap(Map<String, dynamic> map) {
    return LocationInfo(
      latitude: map['latitude'],
      longitude: map['longitude'],
      timestamp: DateTime.parse(map['timestamp']),
    );
  }
}

class DeviceDatabaseHelper {
  static final DeviceDatabaseHelper _instance = DeviceDatabaseHelper._internal();
  static Database? _database;
  // In-memory storage for web platform
  static List<Map<String, dynamic>> _webDeviceInfo = [];

  factory DeviceDatabaseHelper() => _instance;

  DeviceDatabaseHelper._internal();

  Future<Database?> get database async {
    if (kIsWeb) {
      // Web platform doesn't support SQLite directly
      return null;
    }
    
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    if (!kIsWeb) {
      Directory documentsDirectory = await getApplicationDocumentsDirectory();
      String path = join(documentsDirectory.path, 'device_info.db');
      return await openDatabase(
        path,
        version: 1,
        onCreate: _onCreate,
      );
    }
    throw UnsupportedError('SQLite database is not supported on web platform');
  }

  // Cập nhật phương thức _onCreate để thêm bảng location_info
  Future<void> _onCreate(Database db, int version) async {
    // Tạo bảng device_info
    await db.execute(
      'CREATE TABLE device_info('
      'id INTEGER PRIMARY KEY AUTOINCREMENT, '
      'deviceId TEXT, '
      'deviceName TEXT, '
      'deviceModel TEXT, '
      'batteryLevel REAL, '
      'freeStorage REAL, '
      'isBluetoothOn INTEGER, '
      'isWifiOn INTEGER, '
      'isGpsOn INTEGER, '
      'timestamp TEXT'
      ')',
    );
    
    // Tạo bảng location_info
    await db.execute(
      'CREATE TABLE location_info('
      'id INTEGER PRIMARY KEY AUTOINCREMENT, '
      'latitude REAL, '
      'longitude REAL, '
      'timestamp TEXT'
      ')',
    );
  }

  Future<int> saveDeviceInfo(DeviceInfo deviceInfo) async {
    if (kIsWeb) {
      // For web, store in memory
      final deviceInfoMap = deviceInfo.toMap();
      _webDeviceInfo.add(deviceInfoMap);
      return _webDeviceInfo.length;
    } else {
      final db = await database;
      if (db == null) return -1;
      
      return await db.insert(
        'device_info',
        deviceInfo.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
  }

  Future<List<DeviceInfo>> getDeviceInfoHistory() async {
    List<Map<String, dynamic>> maps = [];
    
    if (kIsWeb) {
      // For web, retrieve from memory
      maps = _webDeviceInfo;
    } else {
      final db = await database;
      if (db != null) {
        maps = await db.query('device_info', orderBy: 'timestamp DESC');
      }
    }

    return List.generate(maps.length, (i) {
      return DeviceInfo.fromMap(maps[i]);
    });
  }

  Future<DeviceInfo?> getLatestDeviceInfo() async {
    List<DeviceInfo> infoList = await getDeviceInfoHistory();
    if (infoList.isNotEmpty) {
      return infoList.first;
    }
    return null;
  }

  Future<int> clearDeviceInfoHistory() async {
    if (kIsWeb) {
      // For web, clear memory storage
      int count = _webDeviceInfo.length;
      _webDeviceInfo = [];
      return count;
    } else {
      final db = await database;
      if (db == null) return 0;
      
      return await db.delete('device_info');
    }
  }

  // Thêm phương thức để lưu thông tin vị trí
  Future<int> saveLocationInfo(LocationInfo locationInfo) async {
    if (kIsWeb) {
      // For web, store in memory
      final locationInfoMap = locationInfo.toMap();
      _webLocationInfo.add(locationInfoMap);
      return _webLocationInfo.length;
    } else {
      final db = await database;
      if (db == null) return -1;
      
      return await db.insert(
        'location_info',
        locationInfo.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
  }

  // Thêm phương thức để lấy lịch sử vị trí
  Future<List<LocationInfo>> getLocationInfoHistory() async {
    List<Map<String, dynamic>> maps = [];
    
    if (kIsWeb) {
      // For web, retrieve from memory
      maps = _webLocationInfo;
    } else {
      final db = await database;
      if (db != null) {
        maps = await db.query('location_info', orderBy: 'timestamp DESC');
      }
    }

    return List.generate(maps.length, (i) {
      return LocationInfo.fromMap(maps[i]);
    });
  }

  // Thêm phương thức để xóa lịch sử vị trí
  Future<int> clearLocationInfoHistory() async {
    if (kIsWeb) {
      // For web, clear memory storage
      int count = _webLocationInfo.length;
      _webLocationInfo = [];
      return count;
    } else {
      final db = await database;
      if (db == null) return 0;
      
      return await db.delete('location_info');
    }
  }

  // Thêm biến để lưu thông tin vị trí cho web
  static List<Map<String, dynamic>> _webLocationInfo = [];
}