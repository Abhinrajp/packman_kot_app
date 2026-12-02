import 'package:flutter/material.dart';
import 'package:hive/hive.dart';
import 'package:packman_kot_app/app/app_routes.dart';
import 'package:packman_kot_app/app/app_theme.dart';
import 'package:packman_kot_app/model/pos_session.dart';
import 'package:packman_kot_app/providers/providers.dart';
import 'package:packman_kot_app/services/getit_injection.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  configureDependencies();

  try {
    final appDocumentDirectory = await getApplicationDocumentsDirectory();
    Hive.init(appDocumentDirectory.path);
    if (!Hive.isAdapterRegistered(0)) {
      Hive.registerAdapter(PosSessionAdapter());
    }
  } catch (err) {
    debugPrint('Hive initialization fallback to in-memory session: $err');
  }

  runApp(
    MultiProvider(
      providers: providers,
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      routerConfig: AppRoutes.router,
      title: 'Packman Restaurant KOT',
      theme: AppTheme.theme,
      debugShowCheckedModeBanner: false,
    );
  }
}
