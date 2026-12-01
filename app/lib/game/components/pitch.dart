import 'dart:ui';

import 'package:tehillah/game/art/stadium_painter.dart';
import 'package:tehillah/game/components/scene_layer.dart';
import 'package:tehillah/game/geometry/pitch_projection.dart';
import 'package:tehillah/theme/tokens.dart';

/// The stadium behind everything: sky, stand and crowd, boards, mown grass and
/// the markings. It is painted once for the current size and palette into a
/// picture and replayed every frame. It is the bottom layer.
class Pitch extends SceneLayer {
  Pitch() : super(priority: 0);

  Picture? _picture;
  double _width = -1;
  double _height = -1;
  PaletteMode? _mode;
  Color? _grass;

  @override
  void paintScene(Canvas canvas, PitchProjection p, AppPalette c) {
    final bool stale = _picture == null ||
        _width != p.width ||
        _height != p.height ||
        _mode != c.mode ||
        _grass != c.pitchGrass;
    if (stale) {
      _picture?.dispose();
      _picture = StadiumPainter.build(p, c);
      _width = p.width;
      _height = p.height;
      _mode = c.mode;
      _grass = c.pitchGrass;
    }
    canvas.drawPicture(_picture!);
  }

  @override
  void onRemove() {
    _picture?.dispose();
    _picture = null;
    super.onRemove();
  }
}
