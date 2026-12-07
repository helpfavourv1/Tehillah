import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:tehillah/core/ports/audio_port.dart';
import 'package:tehillah/platform/audio_service.dart';

void main() {
  test('every sound effect, the menu loop and the crowd loop exist as audio files', () {
    final List<String> paths = <String>[
      for (final SoundEffect e in SoundEffect.values) AudioService.assetFor(e),
      AudioService.menuLoopAsset,
      AudioService.crowdLoopAsset,
    ];
    for (final String path in paths) {
      final File file = File('assets/$path');
      expect(file.existsSync(), isTrue, reason: '$path is missing; run tools/gen_audio.py');
      expect(file.lengthSync(), greaterThan(1000), reason: '$path is empty');
    }
  });
}
