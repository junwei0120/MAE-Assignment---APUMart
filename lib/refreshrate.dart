import 'package:flutter/material.dart';

class RefreshRateTestPage extends StatelessWidget {
  const RefreshRateTestPage({super.key});

  @override
  Widget build(BuildContext context) {
    final display = View.of(context).display;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Refresh Rate'),
      ),
      body: Center(
        child: Text(
          '${display.refreshRate.toStringAsFixed(0)} Hz',
          style: const TextStyle(
            fontSize: 30,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}