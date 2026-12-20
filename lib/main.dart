import 'package:flutter/material.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:provider/provider.dart';

import 'l10n/app_localizations.dart';
import 'screens/browser_screen.dart';
import 'services/download_service.dart';
import 'services/storage_service.dart';
import 'state/browser_manager.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // The app targets Android only. Enable web view remote debugging so the
  // page can be inspected via chrome://inspect in debug builds.
  try {
    await InAppWebViewController.setWebContentsDebuggingEnabled(true);
  } catch (_) {
    // Not fatal if the engine version does not expose this.
  }

  final manager = BrowserManager(StorageService(), DownloadService());
  await manager.init();

  runApp(TraeBrowserApp(manager: manager));
}

/// Root widget: injects the [BrowserManager], wires up localization and theming.
class TraeBrowserApp extends StatelessWidget {
  const TraeBrowserApp({super.key, required this.manager});

  final BrowserManager manager;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: manager,
      // Consumer so a language change in Settings rebuilds [MaterialApp] with
      // the new locale.
      child: Consumer<BrowserManager>(
        builder: (context, manager, _) => MaterialApp(
          onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
          debugShowCheckedModeBanner: false,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: manager.locale, // null => follow the device language
          theme: ThemeData(
            useMaterial3: true,
            colorScheme:
                ColorScheme.fromSeed(seedColor: const Color(0xFF2563EB)),
          ),
          darkTheme: ThemeData(
            useMaterial3: true,
            colorScheme: ColorScheme.fromSeed(
              seedColor: const Color(0xFF2563EB),
              brightness: Brightness.dark,
            ),
          ),
          home: const BrowserScreen(),
        ),
      ),
    );
  }
}
