import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'home_shell.dart';

/// Stránka otevřená ve vedlejším panelu rozdělené obrazovky místo sekce
/// (např. náhled nebo zápisník přípravy vedle jejího editoru).
@immutable
class SidePage {
  const SidePage(this.key, this.builder);

  /// Co je otevřené (jiná stránka = nový panel).
  final String key;
  final WidgetBuilder builder;
}

class SidePageController extends Notifier<SidePage?> {
  @override
  SidePage? build() {
    // Bez rozdělení obrazovky není „vedle“.
    ref.listen(splitViewProvider, (_, split) {
      if (!split) state = null;
    });
    return null;
  }

  void open(SidePage page) => state = page;
  void close() => state = null;
}

final sidePageProvider = NotifierProvider<SidePageController, SidePage?>(
  SidePageController.new,
);

/// Otevře stránku vedle (a zapne rozdělenou obrazovku).
void openBeside(WidgetRef ref, SidePage page) {
  ref.read(splitViewProvider.notifier).set(true);
  ref.read(sidePageProvider.notifier).open(page);
}
