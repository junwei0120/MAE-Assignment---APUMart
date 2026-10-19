import 'package:apumart/firebase_options.dart';
import 'package:apumart/core/routes/navigator_key.dart';
import 'package:apumart/services/notification/notification_service.dart';
import 'package:apumart/core/themes/dark_maode.dart';
import 'package:apumart/core/themes/light_mode.dart';
import 'package:apumart/core/themes/theme_mode.dart';
import 'package:apumart/services/session_service.dart';
import 'package:apumart/views/shared/connection.dart';
import 'package:bot_toast/bot_toast.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:provider/provider.dart';


void main() async {
  WidgetsFlutterBinding.ensureInitialized();


  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  await checkSessionOnStartup();
  
  await GoogleSignIn.instance.initialize();

  await NotificationService().initialize();

  runApp(
    ChangeNotifierProvider(
      create: (context) => ThemeProvider(),
      child: MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {

     final themeProvider = Provider.of<ThemeProvider>(context);

    return MaterialApp(
      title: 'APUMart',
      builder: BotToastInit(),
      navigatorObservers: [BotToastNavigatorObserver()],
      navigatorKey: navigatorKey,
      debugShowCheckedModeBanner: false,
      darkTheme: darkMode,
      theme: lightMode,
      themeMode: themeProvider.themeMode,
      home: ConnectionCheckScreen(),
    );
  }
}

