import 'dart:async';

import 'package:flutter/foundation.dart' show LicenseEntry, LicenseParagraph, LicenseRegistry;
import 'package:flutter/widgets.dart';
import 'package:tehillah/app/labels_of.dart';
import 'package:tehillah/core/catalog/license_catalog.dart';
import 'package:tehillah/core/models/license_notice.dart';
import 'package:tehillah/l10n/labels.dart';
import 'package:tehillah/providers/app_scope.dart';
import 'package:tehillah/providers/feedback_provider.dart';
import 'package:tehillah/screens/licenses_screen.dart';

/// Every notice: scripture, fonts and icons from the catalogue, then the
/// licences of the Flutter framework and packages from Flutter's registry.
class LicensesPage extends StatefulWidget {
  const LicensesPage({super.key});

  @override
  State<LicensesPage> createState() => _LicensesPageState();
}

class _LicensesPageState extends State<LicensesPage> {
  List<LicenseNotice> _packages = const <LicenseNotice>[];
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _started = true;
      unawaited(_loadPackages(labelsOf(context).l.licPackage));
    }
  }

  Future<void> _loadPackages(String licenseLabel) async {
    final List<LicenseNotice> found = <LicenseNotice>[];
    int n = 0;
    await for (final LicenseEntry entry in LicenseRegistry.licenses) {
      final String text = entry.paragraphs
          .map((LicenseParagraph p) => '${'  ' * p.indent}${p.text}')
          .join('\n');
      found.add(LicenseNotice(
        id: 'package.${n++}',
        title: entry.packages.join(', '),
        license: licenseLabel,
        attribution: text,
      ));
    }
    if (mounted) {
      setState(() => _packages = found);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppServices s = AppScope.of(context);
    final Labels labels = labelsOf(context);
    return LicensesScreen(
      labels: labels.licenses(),
      notices: <LicenseNotice>[...LicenseCatalog.all, ..._packages],
      onOpenLink: (String url) => unawaited(() async {
        if (!await s.url.openLink(url)) {
          s.feedback.show(labels.l.feedbackLinkFailed, tone: FeedbackTone.failure);
        }
      }()),
      onBack: () => Navigator.of(context).pop(),
    );
  }
}
