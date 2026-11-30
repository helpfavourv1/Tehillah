import 'package:flutter/widgets.dart';

/// Last-resort screen when startup itself fails, before any localisation or
/// theme exists. It exists so a startup fault is visible instead of leaving
/// the launch screen up forever. Fixed English is deliberate: no resources can
/// be assumed to have loaded.
class BootFailureApp extends StatelessWidget {
  const BootFailureApp({required this.error, this.stack, super.key});

  final Object error;
  final StackTrace? stack;

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: ColoredBox(
        color: const Color(0xFFF2F2F7),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const Text(
                    'Tehillah Soccer could not start.', // l10n-ok: no resources exist yet
                    style: TextStyle(
                      color: Color(0xFF1C1C1E),
                      fontSize: 22,
                      fontWeight: FontWeight.w600,
                      decoration: TextDecoration.none,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    '$error${stack == null ? '' : '\n\n$stack'}',
                    style: const TextStyle(
                      color: Color(0xFF3C3C43),
                      fontSize: 12,
                      decoration: TextDecoration.none,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
