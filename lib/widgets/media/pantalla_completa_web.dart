import 'dart:async';
import 'dart:html' as html;

Stream<bool> get cambiosPantallaCompleta => html.document.onFullscreenChange
    .map((_) => html.document.fullscreenElement != null);

Future<void> cambiarPantallaCompleta(bool activar) async {
  if (activar) {
    await html.document.documentElement?.requestFullscreen();
  } else if (html.document.fullscreenElement != null) {
    html.document.exitFullscreen();
  }
}
