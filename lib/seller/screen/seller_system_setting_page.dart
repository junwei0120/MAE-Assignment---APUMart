import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';

class SellerSystemSettingPage extends StatefulWidget {
  const SellerSystemSettingPage({super.key});

  @override
  State<SellerSystemSettingPage> createState() =>
      _SellerSystemSettingPageState();
}

class _SellerSystemSettingPageState extends State<SellerSystemSettingPage> {
  PermissionStatus locationStatus = PermissionStatus.denied;

  PermissionStatus microphoneStatus = PermissionStatus.denied;

  PermissionStatus photoStatus = PermissionStatus.denied;

  PermissionStatus cameraStatus = PermissionStatus.denied;

  PermissionStatus fileStatus = PermissionStatus.denied;

  @override
  void initState() {
    super.initState();
    _loadPermissions();
  }

  Future<void> _loadPermissions() async {
    final location = await Permission.location.status;

    final microphone = await Permission.microphone.status;

    final photos = await Permission.photos.status;

    final camera = await Permission.camera.status;

    final file = await Permission.storage.status;

    if (!mounted) return;

    setState(() {
      locationStatus = location;
      microphoneStatus = microphone;
      photoStatus = photos;
      cameraStatus = camera;
      fileStatus = file;
    });
  }

  Future<void> _requestPermission(Permission permission) async {
    final status = await permission.request();

    if (!mounted) return;

    setState(() {
      if (permission == Permission.location) {
        locationStatus = status;
      } else if (permission == Permission.microphone) {
        microphoneStatus = status;
      } else if (permission == Permission.photos) {
        photoStatus = status;
      } else if (permission == Permission.camera) {
        cameraStatus = status;
      } else if (permission == Permission.storage) {
        fileStatus = status;
      }
    });
  }

  String _permissionText(PermissionStatus status) {
    if (status.isGranted) {
      return 'Allow';
    }

    if (status.isLimited) {
      return 'Limited';
    }

    if (status.isPermanentlyDenied) {
      return 'Go to Settings';
    }

    if (status.isDenied) {
      return "Don't Allow";
    }

    return 'Not Set';
  }

  Color _permissionColor(PermissionStatus status, ColorScheme theme) {
    if (status.isGranted) {
      return Colors.green;
    }

    if (status.isLimited) {
      return Colors.orange;
    }

    return theme.secondary;
  }

  Future<void> _handlePermission(
    Permission permission,
    PermissionStatus status,
  ) async {
    // permanent denied go to open setting
    if (status.isPermanentlyDenied) {
      await openAppSettings();
      return;
    }

    await _requestPermission(permission);

    PermissionStatus newStatus = status;

    if (permission == Permission.location) {
      newStatus = await Permission.location.status;
    } else if (permission == Permission.microphone) {
      newStatus = await Permission.microphone.status;
    } else if (permission == Permission.photos) {
      newStatus = await Permission.photos.status;
    } else if (permission == Permission.camera) {
      newStatus = await Permission.camera.status;
    } else if (permission == Permission.storage) {
      newStatus = await Permission.storage.status;
    }

    if (newStatus.isPermanentlyDenied && mounted) {
      await openAppSettings();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(onPressed: (){
          Navigator.pop(context);
        }, icon: Icon(Icons.arrow_back_ios_new)),
        backgroundColor: Colors.transparent,
        foregroundColor: theme.primary,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        toolbarHeight: 75,
        title: const Text("System Settings"),
        centerTitle: true,
        systemOverlayStyle: Theme.of(context).brightness == Brightness.dark
            ? SystemUiOverlayStyle.light
            : SystemUiOverlayStyle.dark,
        flexibleSpace: ClipRRect(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 50.0, sigmaY: 50.0),
            child: Container(
              decoration: BoxDecoration(
                color: theme.surface.withValues(alpha: 0),
                border: Border(
                  bottom: BorderSide(
                    color: Colors.white.withValues(alpha: 0.2),
                    width: 1,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),

      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(8.0),
          child: Container(
            decoration: BoxDecoration(
              color: theme.onPrimary,
              borderRadius: BorderRadius.circular(15),
              border: Border.all(color: Colors.grey.withValues(alpha: 0.15)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black12.withValues(alpha: 0.12),
                  offset: const Offset(0, 2),
                ),
              ],
            ),

            child: ListView(
              shrinkWrap: true,
              children: [
                _permissionTile(
                  icon: Icons.location_on_outlined,
                  title: 'Location',
                  status: locationStatus,
                  permission: Permission.location,
                  theme: theme,
                ),

                _permissionTile(
                  icon: Icons.mic_none_outlined,
                  title: 'Microphone',
                  status: microphoneStatus,
                  permission: Permission.microphone,
                  theme: theme,
                ),

                _permissionTile(
                  icon: Icons.photo_outlined,
                  title: 'Photos',
                  status: photoStatus,
                  permission: Permission.photos,
                  theme: theme,
                ),

                _permissionTile(
                  icon: Icons.camera_alt_outlined,
                  title: 'Camera',
                  status: cameraStatus,
                  permission: Permission.camera,
                  theme: theme,
                ),

                _permissionTile(
                  icon: Icons.folder_outlined,
                  title: 'File',
                  status: fileStatus,
                  permission: Permission.storage,
                  theme: theme,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _permissionTile({
    required IconData icon,
    required String title,
    required PermissionStatus status,
    required Permission permission,
    required ColorScheme theme,
  }) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () {
          _handlePermission(permission, status);
        },

        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),

          child: ListTile(
            leading: Icon(icon, color: theme.secondary, size: 23),

            title: Text(
              title,
              style: TextStyle(color: theme.primary, fontSize: 15),
            ),

            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _permissionText(status),
                  style: TextStyle(
                    color: _permissionColor(status, theme),
                    fontSize: 14,
                  ),
                ),

                const SizedBox(width: 6),

                Icon(Icons.chevron_right, color: theme.secondary, size: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
