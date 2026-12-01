import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'auth_page.dart';
import 'home_shell.dart';
import 'startup_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  const url = String.fromEnvironment('SUPABASE_URL');
  const key = String.fromEnvironment('SUPABASE_KEY');

  if (url.isEmpty || key.isEmpty) {
    runApp(const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'Konfigurasi kosong. Jalankan dengan --dart-define-from-file=supabase.json',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ),
    ));
    return;
  }

  runApp(StartupPage(
    initialize: () async {
      await Supabase.initialize(url: url, publishableKey: key);
    },
    ready: const SmartEnergyApp(),
  ));
}

class SmartEnergyApp extends StatefulWidget {
  const SmartEnergyApp({super.key});

  @override
  State<SmartEnergyApp> createState() => _SmartEnergyAppState();
}

class _SmartEnergyAppState extends State<SmartEnergyApp> {
  final _auth = Supabase.instance.client.auth;
  late final _events = _auth.onAuthStateChange;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SmartEnergy',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorSchemeSeed: Colors.green,
        useMaterial3: true,
      ),
      home: StreamBuilder<AuthState>(
        stream: _events,
        builder: (context, snapshot) {
          final user = _auth.currentSession?.user;
          if (user == null) return const AuthPage();
          return HomeShell(key: ValueKey(user.id));
        },
      ),
    );
  }
}
