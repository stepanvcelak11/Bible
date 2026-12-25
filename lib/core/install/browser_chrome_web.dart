import 'dart:js_interop';

import 'package:flutter/widgets.dart';

@JS('bibleSetThemeColor')
external void _setThemeColor(String color);

void setThemeColor(Color color) {
  final hex = (color.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0');
  try {
    _setThemeColor('#$hex');
  } catch (_) {
    // Starší index.html bez funkce – nic.
  }
}

extension type _MediaQueryList._(JSObject _) implements JSObject {
  external bool get matches;
}

@JS('matchMedia')
external _MediaQueryList _matchMedia(String query);

bool hasMouse() {
  try {
    return _matchMedia('(hover: hover) and (pointer: fine)').matches;
  } catch (_) {
    return false;
  }
}
