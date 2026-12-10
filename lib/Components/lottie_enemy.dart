import 'package:flame/components.dart';
import 'package:material_ui/material_ui.dart';
import '../game_controller.dart';
import 'Util/knows_game_size.dart';

class LottieEnemy extends SpriteComponent with KnowsGameSize {
  final GameController gameController;
  bool isDead = false;

  LottieEnemy(
    this.gameController, {
    super.sprite,
    super.position,
    super.size,
  }) {
    anchor = Anchor.center;
  }

  @override
  void render(Canvas canvas) {
    if (isDead) return;
    super.render(canvas);
  }
}
