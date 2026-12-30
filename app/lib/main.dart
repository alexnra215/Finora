import 'package:flutter/material.dart';

import 'app.dart';
import 'data/database.dart';
import 'data/repository.dart';
import 'state.dart';
import 'theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const Bootstrap());
}

/// Menampilkan splash FINORA selagi database dibuka.
class Bootstrap extends StatefulWidget {
  const Bootstrap({super.key});

  @override
  State<Bootstrap> createState() => _BootstrapState();
}

class _BootstrapState extends State<Bootstrap> {
  late Future<AppState> _future = _open();

  Future<AppState> _open() async {
    final state = AppState(FinoraRepository(await openFinoraDatabase()));
    await state.reload();
    return state;
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<AppState>(
      future: _future,
      builder: (context, snapshot) {
        final state = snapshot.data;
        if (state != null) return FinoraApp(state: state);
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'FINORA',
          home: Scaffold(
            backgroundColor: FinoraColors.navy,
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Image.asset('assets/logo.png', width: 96, height: 96),
                    const SizedBox(height: 16),
                    const Text(
                      'FINORA',
                      style: TextStyle(
                        color: FinoraColors.gold,
                        fontSize: 28,
                        letterSpacing: 6,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Your Money. Your Future.',
                      style: TextStyle(color: FinoraColors.ivory),
                    ),
                    if (snapshot.hasError) ...[
                      const SizedBox(height: 24),
                      Text(
                        'Database tidak dapat dibuka. Data Anda tidak dihapus.\n'
                        '${snapshot.error}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: FinoraColors.ivory),
                      ),
                      const SizedBox(height: 12),
                      FilledButton(
                        onPressed: () => setState(() => _future = _open()),
                        child: const Text('Coba lagi'),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
