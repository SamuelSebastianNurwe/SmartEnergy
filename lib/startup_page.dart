
import 'package:flutter/material.dart';

class StartupPage extends StatefulWidget {
  const StartupPage({
    super.key,
    required this.initialize,
    required this.ready,
  });

  final Future<void> Function() initialize;
  final Widget ready;

  @override
  State<StartupPage> createState() => _StartupPageState();
}

class _StartupPageState extends State<StartupPage> {
  late Future<void> _loading;

  @override
  void initState() {
    super.initState();
    _loading = _initialize();
  }

  Future<void> _initialize() async {
    await Future.wait([
      widget.initialize(),
      Future<void>.delayed(const Duration(seconds: 3)),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<void>(
      future: _loading,
      builder: (context, state) {
        if (state.connectionState == ConnectionState.done &&
            !state.hasError) {
          return widget.ready;
        }

        return MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            colorSchemeSeed: Colors.green,
            useMaterial3: true,
          ),
          home: Scaffold(
            backgroundColor: const Color(0xFFF7FAF2),
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: Colors.green.shade700,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.bolt_rounded,
                      color: Colors.amberAccent,
                      size: 70,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'SmartEnergy',
                    style: TextStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.bold,
                      color: Colors.green.shade900,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Monitoring Konsumsi Listrik Rumah Tangga',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.black54,
                    ),
                  ),
                  const SizedBox(height: 30),
                  if (state.hasError) ...[
                    const Text(
                      'Gagal menyiapkan aplikasi.',
                      style: TextStyle(color: Colors.red),
                    ),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: () {
                        setState(() {
                          _loading = _initialize();
                        });
                      },
                      child: const Text('Coba Lagi'),
                    ),
                  ] else
                    const CircularProgressIndicator(
                      color: Colors.green,
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
