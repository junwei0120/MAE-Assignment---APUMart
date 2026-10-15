import 'dart:ui';

import 'package:apumart/services/location.service.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class SellerLocalNotification extends StatefulWidget {
  const SellerLocalNotification({super.key});

  @override
  State<SellerLocalNotification> createState() =>
      _SellerLocalNotificationState();
}

class _SellerLocalNotificationState extends State<SellerLocalNotification> {

  final LocationService _locationService = LocationService();

  bool _locationEnabled = false;
  bool _locationLoading = false;

  Future<void> _toggleLocation(bool value) async {
    setState(() {
      _locationLoading = true;
    });

    try {
      if (value) {

        final started = await _locationService.startLocationUpdates();

        if (started) {
          setState(() {
            _locationEnabled = true;
          });

        } else {
          setState(() {
            _locationEnabled = false;
          });

        }
      } else {

        await _locationService.stopLocationUpdates();

        setState(() {
          _locationEnabled = false;
        });

      }
    } catch (e) {
      debugPrint('❌ Location toggle error: $e');

      setState(() {
        _locationEnabled = false;
      });
    } finally {
      if (mounted) {
        setState(() {
          _locationLoading = false;
        });
      }
    }
  }

  @override
  void initState() {
    super.initState();

    _restoreLocation();
  }

  Future<void> _restoreLocation() async {
    final enabled =
        await _locationService.getSavedLocationEnabled();

    if (!enabled) {
      if (!mounted) return;

      setState(() {
        _locationEnabled = false;
      });

      return;
    }

    // Previously enabled, start location again.
    final started =
        await _locationService.restoreLocation();

    if (!mounted) return;

    setState(() {
      _locationEnabled = started;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          onPressed: () {
            Navigator.pop(context);
          },
          icon: Icon(Icons.arrow_back_ios_new),
        ),
        backgroundColor: const Color.fromARGB(0, 0, 0, 0),
        foregroundColor: theme.primary,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        toolbarHeight: 75,
        title: Text("Notification"),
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
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            child: Container(
              decoration: BoxDecoration(
                        color: theme.onPrimary,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: Colors.grey.withValues(alpha: 0.15),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black12.withValues(alpha: 0.12),
                            offset: Offset(0, 2),
                          ),
                        ],
                      ),
              child: Padding(
                padding: const EdgeInsets.all(8.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Location Updates',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                        ),
                
                        CupertinoSwitch(
                          value: _locationEnabled,
                          onChanged: _locationLoading
                              ? null
                              : (bool value) async {
                                  await _toggleLocation(value);
                                },
                        ),
                      ],
                    ),
                
                    Text(
                      _locationEnabled
                          ? 'Location updates are running.'
                          : 'Location updates are turned off.',
                      style: const TextStyle(
                        fontSize: 13,
                        color: CupertinoColors.secondaryLabel,
                      ),
                    ),
                
                    const SizedBox(height: 4),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
