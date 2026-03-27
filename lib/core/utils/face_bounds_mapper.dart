import 'dart:ui';

class FaceBoundsMapper {
  FaceBoundsMapper._();

  static Rect mirrorHorizontally(Rect rect, Size stageSize) {
    return Rect.fromLTRB(
      stageSize.width - rect.right,
      rect.top,
      stageSize.width - rect.left,
      rect.bottom,
    );
  }
}
