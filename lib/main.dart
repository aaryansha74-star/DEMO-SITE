import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'router/app_router.dart';
import 'services/local_storage_service.dart';
import 'state/app_state.dart';
import 'theme/skyore_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final appState = AppState(storage: LocalStorageService());
  await appState.init();
  final router = buildAppRouter(appState);

  runApp(
    ChangeNotifierProvider<AppState>.value(
      value: appState,
      child: SkyoreApp(router: router),
    ),
  );
}

class SkyoreApp extends StatelessWidget {
  const SkyoreApp({super.key, required this.router});

  final GoRouter router;

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Skyore',
      debugShowCheckedModeBanner: false,
      theme: buildSkyoreTheme(),
      routerConfig: router,
    );
  }
}
