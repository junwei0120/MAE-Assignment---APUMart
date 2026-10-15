import 'dart:ui';

import 'package:apumart/core/themes/theme_mode.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

class SellerDisplayPage extends StatefulWidget {
  const SellerDisplayPage({super.key});

  @override
  State<SellerDisplayPage> createState() => _SellerDisplayPageState();
}

class _SellerDisplayPageState extends State<SellerDisplayPage> {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        // backgroundColor: theme.surface,
        leading: IconButton(onPressed: (){
          Navigator.pop(context);
        }, icon: Icon(Icons.arrow_back_ios_new)),
        backgroundColor: const Color.fromARGB(0, 0, 0, 0),
        foregroundColor: theme.primary,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        toolbarHeight: 75,
        title: Text("Display Settings"),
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
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          child: Column(
            children: [
              Container(
                decoration: BoxDecoration(
                  color: theme.onPrimary,
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(
                    color: Colors.grey.withValues(alpha: 0.15),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black12.withValues(alpha: 0.12),
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  child: Row(
                    children: [
                      Text("Change Display Mode", style: TextStyle(
                        color: theme.primary,
                        fontWeight: FontWeight.w500
                      ),),
                      const Spacer(),
                      DropdownButton<ThemeMode>(
                        value: context.watch<ThemeProvider>().themeMode,
                        dropdownColor: theme.onPrimary,
                        borderRadius: BorderRadius.circular(15),
                          onChanged: (ThemeMode? mode) {
                            if (mode != null) {
                              context.read<ThemeProvider>().setThemeMode(mode);
                            }
                          },
                        items: const [
                          DropdownMenuItem(
                            value: ThemeMode.light,
                            child: Text("Ligt Mode")),
                          DropdownMenuItem(
                            value: ThemeMode.dark,
                            child: Text("Dark Mode")),
                          DropdownMenuItem(
                            value: ThemeMode.system,
                            child: Text("System")),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
