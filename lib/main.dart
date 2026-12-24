import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'data/catalog.dart';
import 'data/lang.dart';
import 'data/store.dart';
import 'screens/login.dart';
import 'screens/shell.dart';
import 'theme/tokens.dart';
import 'widgets/lang_fade.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  T.loadDevanagari();
  runApp(ChangeNotifierProvider(create: (_) => Store(), child: const ClinicApp()));
}

class ClinicApp extends StatelessWidget {
  const ClinicApp({super.key});
  @override
  Widget build(BuildContext context) {
    final loggedIn = context.select<Store, bool>((s) => s.me != null);
    return MaterialApp(
      title: clinicName,
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      locale: switch (context.select<Store, Lang>((s) => s.lang)) { Lang.en => const Locale('en', 'IN'), Lang.mr => const Locale('mr'), Lang.hi => const Locale('hi') },
      supportedLocales: const [Locale('en', 'IN'), Locale('en'), Locale('mr'), Locale('hi')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      builder: (_, child) => LangFade(child: child!),
      home: AnimatedSwitcher(
        duration: const Duration(milliseconds: 350),
        child: loggedIn ? const Shell(key: ValueKey('shell')) : const LoginScreen(key: ValueKey('login')),
      ),
    );
  }
}
