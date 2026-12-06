/// The 3D scene looks down +Z, the game's world looks down -Z (the goal sits at
/// z = 0 and the shooter's side is positive). The two differ only by the sign
/// of Z, so everything that crosses over goes through here.
abstract final class SceneSpace {
  /// The scene's Z for a game-world Z.
  static double z(double gameZ) => -gameZ;
}
