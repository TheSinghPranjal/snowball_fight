/// World-space constants shared by physics, rendering and the art generator.
///
/// The battlefield uses a virtual resolution: 720 units tall on wide phones.
/// The y axis points down and [groundY] is where feet touch the snow.
abstract final class GameConstants {
  static const double virtualHeight = 720;

  /// The camera never shows fewer horizontal units than this (matters on 4:3).
  static const double minVisibleWidth = 1440;

  /// Upright tablets show less at once, so the fighters stay a good size.
  static const double minUprightWidth = 1180;
  static const double groundY = 540;

  /// Physics runs at a fixed step so results do not depend on the frame rate.
  static const double fixedStep = 1 / 60;
  static const int maxStepsPerFrame = 5;

  static const double gravity = 900;
  static const double maxProjectileLifetime = 5;
  static const double maxProjectileDistance = 2600;

  static const double playerMaxHealth = 100;
  static const double playerSpeed = 270;
  static const double playerAcceleration = 1500;
  static const double playerDeceleration = 1900;
  static const double throwReload = 0.45;

  static const double dodgeDistance = 150;
  static const double dodgeDuration = 0.32;
  static const double dodgeCooldown = 1.8;

  /// Dodging next to cover up to this height hops over it instead of stopping.
  static const double hopHeight = 130;
  static const double hopReach = 60;
  static const double hopDuration = 0.5;

  /// How fast the held + and - buttons change the aim, per second.
  static const double aimPowerRate = 420;
  static const double aimAngleRate = 30;

  static const double minThrowPower = 380;
  static const double maxThrowPower = 1300;
  static const double minThrowAngle = 12;
  static const double maxThrowAngle = 78;

  static const double bodyWidth = 74;
  static const double bodyHeight = 122;
  static const double throwHeight = 96;

  static const int battleBagSize = 4;
}
