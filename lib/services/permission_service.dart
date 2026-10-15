import 'package:permission_handler/permission_handler.dart';

class PermissionService {
  static Future<PermissionStatus> getStatus(
    Permission permission,
  ) async {
    return await permission.status;
  }

  static Future<PermissionStatus> request(
    Permission permission,
  ) async {
    return await permission.request();
  }

  static Future<bool> openSettings() async {
    return await openAppSettings();
  }
}