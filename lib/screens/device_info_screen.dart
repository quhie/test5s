import 'package:flutter/material.dart';
import '../services/device_info_service.dart';
import '../services/device_database_helper.dart';
import '../services/location_background_service.dart';
import 'package:fluttertoast/fluttertoast.dart';

class DeviceInfoScreen extends StatefulWidget {
  const DeviceInfoScreen({Key? key}) : super(key: key);

  @override
  _DeviceInfoScreenState createState() => _DeviceInfoScreenState();
}

class _DeviceInfoScreenState extends State<DeviceInfoScreen> {
  final DeviceInfoService _deviceInfoService = DeviceInfoService();
  DeviceInfo? _deviceInfo;
  bool _isLoading = true;
  List<DeviceInfo> _deviceInfoHistory = [];
  bool _showHistory = false;
  bool _isBackgroundServiceRunning = false;

  @override
  void initState() {
    super.initState();
    _loadDeviceInfo();
    _initializeBackgroundService();
  }

  Future<void> _initializeBackgroundService() async {
    await LocationBackgroundService.initialize();
  }

  @override
  void dispose() {
    LocationBackgroundService.dispose();
    super.dispose();
  }

  Future<void> _loadDeviceInfo() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final deviceInfo = await _deviceInfoService.getDeviceInfo();
      final deviceInfoHistory = await _deviceInfoService.getDeviceInfoHistory();
      
      setState(() {
        _deviceInfo = deviceInfo;
        _deviceInfoHistory = deviceInfoHistory;
        _isLoading = false;
      });
    } catch (e) {
      print('Error loading device info: $e');
      setState(() {
        _isLoading = false;
      });
      _showErrorToast('Không thể tải thông tin thiết bị');
    }
  }

  Future<void> _saveDeviceInfo() async {
    setState(() {
      _isLoading = true;
    });

    try {
      await _deviceInfoService.saveCurrentDeviceInfo();
      await _loadDeviceInfo(); // Tải lại dữ liệu
      _showSuccessToast('Đã lưu thông tin thiết bị');
    } catch (e) {
      print('Error saving device info: $e');
      _showErrorToast('Không thể lưu thông tin thiết bị');
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _clearDeviceInfoHistory() async {
    setState(() {
      _isLoading = true;
    });

    try {
      await _deviceInfoService.clearDeviceInfoHistory();
      await _loadDeviceInfo(); // Tải lại dữ liệu
      _showSuccessToast('Đã xóa lịch sử thông tin thiết bị');
    } catch (e) {
      print('Error clearing device info history: $e');
      _showErrorToast('Không thể xóa lịch sử thông tin thiết bị');
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _toggleBackgroundService() async {
    setState(() {
      _isLoading = true;
    });

    try {
      if (_isBackgroundServiceRunning) {
        await LocationBackgroundService.stopLocationService();
      } else {
        await LocationBackgroundService.startLocationService();
      }

      setState(() {
        _isBackgroundServiceRunning = !_isBackgroundServiceRunning;
        _isLoading = false;
      });
    } catch (e) {
      print('Error toggling background service: $e');
      _showErrorToast('Không thể ${_isBackgroundServiceRunning ? "dừng" : "bắt đầu"} dịch vụ nền');
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Thông tin thiết bị'),
        actions: [
          IconButton(
            icon: Icon(Icons.save),
            onPressed: _saveDeviceInfo,
            tooltip: 'Lưu thông tin thiết bị',
          ),
          IconButton(
            icon: Icon(_showHistory ? Icons.devices : Icons.history),
            onPressed: _toggleHistoryView,
            tooltip: _showHistory ? 'Xem thông tin hiện tại' : 'Xem lịch sử',
          ),
          IconButton(
            icon: Icon(Icons.delete),
            onPressed: () {
              showDialog(
                context: context,
                builder: (context) => AlertDialog(
                  title: Text('Xác nhận'),
                  content: Text('Bạn có chắc chắn muốn xóa tất cả lịch sử thông tin thiết bị?'),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: Text('Hủy'),
                    ),
                    TextButton(
                      onPressed: () {
                        Navigator.pop(context);
                        _clearDeviceInfoHistory();
                      },
                      child: Text('Xóa'),
                    ),
                  ],
                ),
              );
            },
            tooltip: 'Xóa lịch sử',
          ),
        ],
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator())
          : _showHistory
              ? _buildHistoryView()
              : _buildDeviceInfoView(),
      floatingActionButton: FloatingActionButton(
        onPressed: _toggleBackgroundService,
        backgroundColor: _isBackgroundServiceRunning ? Colors.red : Colors.green,
        child: Icon(_isBackgroundServiceRunning ? Icons.location_off : Icons.location_on),
        tooltip: _isBackgroundServiceRunning ? 'Dừng dịch vụ vị trí nền' : 'Bắt đầu dịch vụ vị trí nền',
      ),
    );
  }

  Widget _buildDeviceInfoView() {
    if (_deviceInfo == null) {
      return Center(child: Text('Không có thông tin thiết bị'));
    }

    return SingleChildScrollView(
      padding: EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildInfoCard(
            title: 'Thông tin cơ bản',
            children: [
              _buildInfoRow('ID thiết bị', _deviceInfo!.deviceId),
              _buildInfoRow('Tên thiết bị', _deviceInfo!.deviceName),
              _buildInfoRow('Model', _deviceInfo!.deviceModel),
            ],
          ),
          SizedBox(height: 16),
          _buildInfoCard(
            title: 'Thông tin hệ thống',
            children: [
              _buildInfoRow('Pin', '${_deviceInfo!.batteryLevel.toStringAsFixed(1)}%'),
              _buildInfoRow('Bộ nhớ trống', '${(_deviceInfo!.freeStorage / 1024).toStringAsFixed(2)} GB'),
            ],
          ),
          SizedBox(height: 16),
          _buildInfoCard(
            title: 'Trạng thái kết nối',
            children: [
              _buildStatusRow('Bluetooth', _deviceInfo!.isBluetoothOn),
              _buildStatusRow('WiFi', _deviceInfo!.isWifiOn),
              _buildStatusRow('GPS', _deviceInfo!.isGpsOn),
            ],
          ),
          SizedBox(height: 16),
          _buildInfoCard(
            title: 'Thời gian',
            children: [
              _buildInfoRow('Cập nhật lúc', _formatDateTime(_deviceInfo!.timestamp)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildHistoryView() {
    if (_deviceInfoHistory.isEmpty) {
      return Center(child: Text('Không có lịch sử thông tin thiết bị'));
    }

    return ListView.builder(
      itemCount: _deviceInfoHistory.length,
      itemBuilder: (context, index) {
        final info = _deviceInfoHistory[index];
        return Card(
          margin: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: ExpansionTile(
            title: Text(_formatDateTime(info.timestamp)),
            subtitle: Text('${info.deviceName} (${info.deviceModel})'),
            children: [
              Padding(
                padding: EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildInfoRow('ID thiết bị', info.deviceId),
                    _buildInfoRow('Pin', '${info.batteryLevel.toStringAsFixed(1)}%'),
                    _buildInfoRow('Bộ nhớ trống', '${(info.freeStorage / 1024).toStringAsFixed(2)} GB'),
                    _buildStatusRow('Bluetooth', info.isBluetoothOn),
                    _buildStatusRow('WiFi', info.isWifiOn),
                    _buildStatusRow('GPS', info.isGpsOn),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildInfoCard({required String title, required List<Widget> children}) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 8),
            ...children,
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(fontWeight: FontWeight.w100)),
          Text(value),
        ],
      ),
    );
  }

  Widget _buildStatusRow(String label, bool isEnabled) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(fontWeight: FontWeight.w500)),
          Row(
            children: [
              Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isEnabled ? Colors.green : Colors.red,
                ),
              ),
              SizedBox(width: 8),
              Text(isEnabled ? 'Bật' : 'Tắt'),
            ],
          ),
        ],
      ),
    );
  }

  String _formatDateTime(DateTime dateTime) {
    return '${dateTime.day}/${dateTime.month}/${dateTime.year} ${dateTime.hour}:${dateTime.minute.toString().padLeft(2, '0')}:${dateTime.second.toString().padLeft(2, '0')}';
  }
  
  void _showSuccessToast(String message) {
    Fluttertoast.showToast(
      msg: message,
      toastLength: Toast.LENGTH_SHORT,
      gravity: ToastGravity.BOTTOM,
      backgroundColor: Colors.green,
      textColor: Colors.white,
    );
  }
  
  void _showErrorToast(String message) {
    Fluttertoast.showToast(
      msg: message,
      toastLength: Toast.LENGTH_SHORT,
      gravity: ToastGravity.BOTTOM,
      backgroundColor: Colors.red,
      textColor: Colors.white,
    );
  }
  
  void _toggleHistoryView() {
    setState(() {
      _showHistory = !_showHistory;
    });
  }
}