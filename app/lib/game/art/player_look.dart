import 'dart:ui';

/// What one figure wears and how it looks. Colours here are the art of the
/// game itself (kits, skin, hair), not interface colours, so they do not change
/// with the light or dark theme.
final class PlayerLook {
  const PlayerLook({
    required this.skin,
    required this.hair,
    required this.hairStyle,
    required this.shirt,
    required this.trim,
    required this.shorts,
    required this.socks,
    required this.boots,
    this.longSleeves = false,
    this.glove,
    this.number,
  });

  final Color skin;
  final Color hair;

  /// 0 short, 1 close-cropped, 2 full and round.
  final int hairStyle;
  final Color shirt;
  final Color trim;
  final Color shorts;
  final Color socks;
  final Color boots;
  final bool longSleeves;
  final Color? glove;
  final int? number;

  PlayerLook withNumber(int? value) => PlayerLook(
        skin: skin,
        hair: hair,
        hairStyle: hairStyle,
        shirt: shirt,
        trim: trim,
        shorts: shorts,
        socks: socks,
        boots: boots,
        longSleeves: longSleeves,
        glove: glove,
        number: value,
      );
}

/// A kit: the colours of a shirt, its trim, shorts and socks.
final class Kit {
  const Kit({required this.shirt, required this.trim, required this.shorts, required this.socks});

  final Color shirt;
  final Color trim;
  final Color shorts;
  final Color socks;
}

/// The fixed colour choices of the game's art.
abstract final class Art {
  static const List<Color> skins = <Color>[
    Color(0xFFF1C9A5),
    Color(0xFFD9A47A),
    Color(0xFFB57B54),
    Color(0xFF8A5A3B),
    Color(0xFF5E3B26),
  ];

  static const List<Color> hairs = <Color>[
    Color(0xFF15110E),
    Color(0xFF2B1B10),
    Color(0xFF4A2F1B),
    Color(0xFF7A5A33),
    Color(0xFF1B1B1D),
  ];

  /// The player's own kit: emerald, with white shorts and socks.
  static const Kit home = Kit(
    shirt: Color(0xFF14A06A),
    trim: Color(0xFFFFFFFF),
    shorts: Color(0xFFF4F6F5),
    socks: Color(0xFF14A06A),
  );

  /// Kits the opponents wear, chosen by the match seed.
  static const List<Kit> opponents = <Kit>[
    Kit(shirt: Color(0xFFD83B3B), trim: Color(0xFFFFFFFF), shorts: Color(0xFF1F2430), socks: Color(0xFFD83B3B)),
    Kit(shirt: Color(0xFF2E67D1), trim: Color(0xFFFFFFFF), shorts: Color(0xFFF4F6F5), socks: Color(0xFF2E67D1)),
    Kit(shirt: Color(0xFFF2C230), trim: Color(0xFF1F2430), shorts: Color(0xFF1F2430), socks: Color(0xFFF2C230)),
    Kit(shirt: Color(0xFF7A3FB5), trim: Color(0xFFFFFFFF), shorts: Color(0xFFF4F6F5), socks: Color(0xFF7A3FB5)),
    Kit(shirt: Color(0xFFEE7B2B), trim: Color(0xFF1F2430), shorts: Color(0xFF1F2430), socks: Color(0xFFEE7B2B)),
    Kit(shirt: Color(0xFF1F2430), trim: Color(0xFFE8B730), shorts: Color(0xFF1F2430), socks: Color(0xFF1F2430)),
  ];

  /// Goalkeeper shirts.
  static const List<Color> keeperShirts = <Color>[
    Color(0xFFE8F03C),
    Color(0xFFFF5FA2),
    Color(0xFF31D0E0),
    Color(0xFFFF8A2B),
  ];

  static const Color bootBlack = Color(0xFF14161B);
  static const Color gloveWhite = Color(0xFFF4F6F5);
  static const Color refereeShirt = Color(0xFFF2D21C);
  static const Color refereeShorts = Color(0xFF14161B);
  static const Color ballBoyBib = Color(0xFFFF7A1A);

  /// Looks for the shooter of [side] and the keeper, from the match [seed].
  static PlayerLook shooter({required bool isPlayer, required int seed}) {
    final Kit kit = isPlayer ? home : opponents[_mix(seed, 3) % opponents.length];
    return PlayerLook(
      skin: skins[_mix(seed, isPlayer ? 11 : 17) % skins.length],
      hair: hairs[_mix(seed, isPlayer ? 13 : 19) % hairs.length],
      hairStyle: _mix(seed, isPlayer ? 5 : 7) % 3,
      shirt: kit.shirt,
      trim: kit.trim,
      shorts: kit.shorts,
      socks: kit.socks,
      boots: bootBlack,
      number: isPlayer ? 10 : 9,
    );
  }

  static PlayerLook keeper({required int seed}) {
    final Color shirt = keeperShirts[_mix(seed, 23) % keeperShirts.length];
    return PlayerLook(
      skin: skins[_mix(seed, 29) % skins.length],
      hair: hairs[_mix(seed, 31) % hairs.length],
      hairStyle: _mix(seed, 37) % 3,
      shirt: shirt,
      trim: const Color(0xFF14161B),
      shorts: const Color(0xFF14161B),
      socks: const Color(0xFF14161B),
      boots: bootBlack,
      longSleeves: true,
      glove: gloveWhite,
    );
  }

  static PlayerLook referee() => const PlayerLook(
        skin: Color(0xFFD9A47A),
        hair: Color(0xFF2B1B10),
        hairStyle: 1,
        shirt: refereeShirt,
        trim: Color(0xFF14161B),
        shorts: refereeShorts,
        socks: refereeShorts,
        boots: bootBlack,
      );

  static PlayerLook ballBoy(int index) => PlayerLook(
        skin: skins[(index * 2 + 1) % skins.length],
        hair: hairs[index % hairs.length],
        hairStyle: index % 3,
        shirt: ballBoyBib,
        trim: const Color(0xFFFFFFFF),
        shorts: const Color(0xFF273045),
        socks: const Color(0xFF273045),
        boots: bootBlack,
      );

  static int _mix(int seed, int salt) {
    int h = (seed ^ (salt * 0x9E3779B1)) & 0x7FFFFFFF;
    h = ((h ^ (h >> 15)) * 0x2C1B3C6D) & 0x7FFFFFFF;
    h = ((h ^ (h >> 12)) * 0x297A2D39) & 0x7FFFFFFF;
    return (h ^ (h >> 15)) & 0x7FFFFFFF;
  }
}
