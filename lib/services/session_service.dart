
import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_auth/firebase_auth.dart';

Future<void> checkSessionOnStartup() async {
  final prefs = await SharedPreferences.getInstance();

  final allowSessionRestore =
      prefs.getBool('allowSessionRestore') ?? false;

  final user = FirebaseAuth.instance.currentUser;

  if (!allowSessionRestore && user != null) {
    await FirebaseAuth.instance.signOut();
  }
}
