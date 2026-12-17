import 'package:flutter/widgets.dart';

/// A nonempty anchor inside the current Flutter view, required by iPad.
class ShareSheetOrigin {
  const ShareSheetOrigin._();

  static Rect resolve([BuildContext? context]) {
    final view = context != null && context.mounted
        ? View.of(context)
        : WidgetsBinding.instance.platformDispatcher.views.first;
    final bounds = Offset.zero & (view.physicalSize / view.devicePixelRatio);
    if (context != null && context.mounted) {
      final box = context.findRenderObject();
      if (box is RenderBox && box.hasSize && box.attached) {
        final anchor =
            (box.localToGlobal(Offset.zero) & box.size).intersect(bounds);
        if (anchor.width > 0 && anchor.height > 0) return anchor;
      }
    }
    // Services without a widget context anchor to the view's centre.
    return Rect.fromCenter(center: bounds.center, width: 1, height: 1);
  }
}
