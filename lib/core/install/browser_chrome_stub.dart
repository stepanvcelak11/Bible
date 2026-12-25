import 'package:flutter/widgets.dart';
import 'package:flutter/foundation.dart';

void setThemeColor(Color color) {}

bool hasMouse() => switch (defaultTargetPlatform) {
  TargetPlatform.windows ||
  TargetPlatform.macOS ||
  TargetPlatform.linux => true,
  _ => false,
};
