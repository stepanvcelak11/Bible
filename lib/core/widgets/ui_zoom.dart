import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers.dart';

/// Velikost celé aplikace (jako lupa v prohlížeči): 1 = běžná.
class UiScale extends Notifier<double> {
  static const min = 0.5;
  static const max = 1.5;

  @override
  double build() => ref.read(appPreferencesProvider).uiScale;

  void set(double value) {
    // Po desetinách (0,5–1,5).
    value = (value.clamp(min, max) * 10).roundToDouble() / 10;
    state = value;
    ref.read(appPreferencesProvider).setUiScale(value);
  }
}

final uiScaleProvider = NotifierProvider<UiScale, double>(UiScale.new);

/// Zmenší / zvětší všechno pod sebou – texty, ikony, tlačítka i okraje.
/// Obsah dostane menší (větší) „obrazovku“ a vykreslí se zvětšený
/// (zmenšený) na celou plochu, takže se rozložení přizpůsobí jako po
/// přiblížení v prohlížeči.
class UiZoom extends StatelessWidget {
  const UiZoom({super.key, required this.scale, required this.child});

  final double scale;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (scale == 1) return child;
    final mq = MediaQuery.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.biggest / scale;
        return FittedBox(
          fit: BoxFit.fill,
          alignment: Alignment.topLeft,
          child: SizedBox.fromSize(
            size: size,
            child: MediaQuery(
              data: mq.copyWith(
                size: size,
                padding: mq.padding / scale,
                viewPadding: mq.viewPadding / scale,
                viewInsets: mq.viewInsets / scale,
                systemGestureInsets: mq.systemGestureInsets / scale,
                // Obrázky v odpovídajícím rozlišení.
                devicePixelRatio: mq.devicePixelRatio * scale,
              ),
              child: child,
            ),
          ),
        );
      },
    );
  }
}
