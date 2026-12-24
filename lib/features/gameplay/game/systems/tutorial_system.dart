import '../hud_state.dart';

/// Walks a first-time player through move → aim → adjust → throw → dodge.
/// Opponents wait politely until the dodge step.
class TutorialSystem {
  TutorialSystem({required bool enabled, required this.simpleThrow})
    : _step = enabled ? TutorialStep.move : TutorialStep.done;

  final bool simpleThrow;
  TutorialStep _step;
  double _dragged = 0;

  TutorialStep get step => _step;
  bool get isActive => _step != TutorialStep.done;
  bool get enemiesMayAct => _step == TutorialStep.dodge || !isActive;

  void onMove() {
    if (_step == TutorialStep.move) _step = TutorialStep.aim;
  }

  void onAim() {
    if (_step == TutorialStep.aim || _step == TutorialStep.move) {
      _step = TutorialStep.adjust;
    }
  }

  void onAdjust(double distance) {
    _dragged += distance;
    if (_step == TutorialStep.adjust && _dragged > 40) {
      _step = TutorialStep.throwIt;
    }
  }

  /// A miss sends the lesson back to aiming, ready for another go.
  void onThrow() {
    if (_step == TutorialStep.adjust || _step == TutorialStep.throwIt) {
      _step = TutorialStep.aim;
      _dragged = 0;
    }
  }

  void onEnemyHit() {
    if (isActive && _step != TutorialStep.dodge) _step = TutorialStep.dodge;
  }

  void onDodge() {
    if (_step == TutorialStep.dodge) _step = TutorialStep.done;
  }

  void skip() => _step = TutorialStep.done;
}
