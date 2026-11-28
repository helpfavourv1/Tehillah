import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:tehillah/app/labels_of.dart';
import 'package:tehillah/core/verses/reader_index.dart';
import 'package:tehillah/l10n/labels.dart';
import 'package:tehillah/providers/app_scope.dart';
import 'package:tehillah/providers/reader_provider.dart';
import 'package:tehillah/screens/reader_search_screen.dart';
import 'package:tehillah/widgets/ad_slot.dart';

/// Full-text search of the Bible in the reader's language.
class ReaderSearchPage extends StatefulWidget {
  const ReaderSearchPage({super.key});

  @override
  State<ReaderSearchPage> createState() => _ReaderSearchPageState();
}

class _ReaderSearchPageState extends State<ReaderSearchPage> {
  final TextEditingController _controller = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _search(AppServices s, String query) async {
    setState(() => _busy = query.trim().isNotEmpty);
    await s.reader.search(query);
    if (mounted) {
      setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppServices s = AppScope.of(context);
    return ListenableBuilder(
      listenable: s.reader,
      builder: (BuildContext context, Widget? child) {
        final Labels labels = labelsOf(context);
        final ReaderState r = s.reader.value;
        return ReaderSearchScreen(
          labels: labels.readerSearch(),
          controller: _controller,
          query: r.query,
          language: r.language,
          busy: _busy,
          results: <SearchResult>[
            for (final SearchHit hit in r.results)
              SearchResult(
                id: hit.ref.toString(),
                reference: labels.verseReference(hit.ref),
                text: hit.text,
              ),
          ],
          onQueryChanged: (String q) => unawaited(_search(s, q)),
          onOpen: (SearchResult result) {
            final String id = result.id;
            for (final SearchHit hit in r.results) {
              if (hit.ref.toString() == id) {
                s.reader.openRef(hit.ref);
                Navigator.of(context).pop();
                return;
              }
            }
          },
          onBack: () {
            s.reader.clearSearch();
            Navigator.of(context).pop();
          },
          bottom: AdSlot(
            state: s.ads,
            onMetrics: (int widthDp, bool keyboardOpen) {
              s.ads.requestBanner(widthDp);
              s.ads.setKeyboardOpen(keyboardOpen);
            },
            bannerBuilder: s.bannerBuilder,
          ),
        );
      },
    );
  }
}
