import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter_scene/scene.dart';

/// The four shirts the figures can wear. Home is the player's side.
enum KitId {
  homeOutfield('assets/models/kits/home_outfield.webp'),
  homeKeeper('assets/models/kits/home_keeper.webp'),
  awayOutfield('assets/models/kits/away_outfield.webp'),
  awayKeeper('assets/models/kits/away_keeper.webp');

  const KitId(this.asset);

  final String asset;
}

/// Decoded kit textures. A figure changes kit by swapping the base colour
/// texture of its materials, so one rigged model serves every team.
final class KitLibrary {
  KitLibrary._(this._textures);

  final Map<KitId, Texture2D> _textures;

  static Future<KitLibrary> load() async {
    final List<Texture2D> decoded = await Future.wait(<Future<Texture2D>>[
      for (final KitId id in KitId.values) decodeAsset(id.asset),
    ]);
    return KitLibrary._(<KitId, Texture2D>{
      for (int i = 0; i < KitId.values.length; i++) KitId.values[i]: decoded[i],
    });
  }

  /// Decodes a bundled picture into a GPU texture.
  static Future<Texture2D> decodeAsset(String asset) async {
    final ByteData data = await rootBundle.load(asset);
    final ui.Codec codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
    final ui.FrameInfo frame = await codec.getNextFrame();
    final Texture2D texture = await Texture2D.fromImage(frame.image, opaque: true);
    frame.image.dispose();
    codec.dispose();
    return texture;
  }

  /// Dresses [figure] in [kit].
  void dress(Node figure, KitId kit) {
    final Texture2D? texture = _textures[kit];
    if (texture != null) {
      _retexture(figure, texture);
    }
  }

  static void _retexture(Node node, TextureSource texture) {
    final Mesh? mesh = node.mesh;
    if (mesh != null) {
      for (final MeshPrimitive primitive in mesh.primitives) {
        final Material material = primitive.material;
        if (material is PhysicallyBasedMaterial && material.baseColorTexture != null) {
          material.baseColorTexture = texture;
        }
      }
    }
    for (final Node child in node.children) {
      _retexture(child, texture);
    }
  }
}
