import '../../domain/systems/ballistics.dart';
import '../components/projectiles/snowball.dart';
import '../components/projectiles/snowball_kind.dart';

/// Owns the snowball pool.
class ProjectileSystem {
  ProjectileSystem(this._mount);

  static const int initialSize = 20;

  /// Adds a new snowball to the world when the pool has to grow.
  final void Function(Snowball) _mount;
  final List<Snowball> pool = [];
  int _throws = 0;

  void prewarm() {
    for (var i = 0; i < initialSize; i++) {
      _grow();
    }
  }

  Snowball _grow() {
    final ball = Snowball();
    pool.add(ball);
    _mount(ball);
    return ball;
  }

  /// A number shared by all balls of a single throw.
  int nextThrowId() => ++_throws;

  Snowball launch({
    required Vec from,
    required Vec velocity,
    required SnowballKind kind,
    required Team team,
    required double damage,
    required int throwId,
  }) {
    final ball = pool.firstWhere((b) => !b.live, orElse: _grow);
    ball.launch(
      from: from,
      launchVelocity: velocity,
      ballKind: kind,
      owner: team,
      baseDamage: damage,
      throwNumber: throwId,
    );
    return ball;
  }

  void retireAll() {
    for (final b in pool) {
      if (b.live) b.retire();
    }
  }
}
