import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'app.dart';
import 'core/storage/app_prefs.dart';
import 'features/auth/presentation/providers/auth_provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final container = ProviderContainer(
    overrides: [appPrefsProvider.overrideWithValue(AppPrefs(prefs))],
  );
  await container.read(authProvider.notifier).restore();
  runApp(UncontrolledProviderScope(container: container, child: const ReViveApp()));
}



//------------Team Members----------------
// Moataz Ibrahim Al-sayed Saleh
// Marwan Amin Ibrahim Amin
// Mariam Mohamed Hassan Al_ganainny
// Mariam Faried Salem Azzam





// test emulator data
// Moataz
// moatazebrahim09@gmail.com
// 22
// Moataz@09
//     9
// 4
// Marwan  marwanamin09@gmail.com  22