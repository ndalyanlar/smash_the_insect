import 'package:flame/components.dart';

mixin KnowsGameSize on Component {
  late Vector2 gameSize;

  @override
  void onGameResize(Vector2 size) {
    // super çağrısı, alt bileşenlerin de yeniden boyutlandırma almasını sağlar.
    super.onGameResize(size);
    gameSize = size;
  }
}
