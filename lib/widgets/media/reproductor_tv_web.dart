import 'dart:async';
import 'dart:html' as html;
import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:ui_web' as ui;

import 'package:flutter/material.dart';

@JS('Hls.isSupported')
external bool _hlsIsSupported();

@JS('Hls')
external JSFunction get _hlsConstructor;

@JS()
extension type _HlsInstance(JSObject _) implements JSObject {
  external void loadSource(String source);
  external void attachMedia(html.VideoElement media);
  external void on(String event, JSFunction callback);
  external void startLoad();
  external void recoverMediaError();
  external void destroy();
}

int _contadorReproductores = 0;

class PantallaTelevision extends StatefulWidget {
  final String nombre;
  final String url;

  const PantallaTelevision({super.key, required this.nombre, required this.url});

  @override
  State<PantallaTelevision> createState() => _PantallaTelevisionState();
}

class _PantallaTelevisionState extends State<PantallaTelevision> {
  late final String _viewType;
  html.VideoElement? _video;
  _HlsInstance? _hls;
  Timer? _reintento;
  int _intentos = 0;
  String? _error;

  @override
  void initState() {
    super.initState();
    _viewType = 'wichi-tv-${_contadorReproductores++}';
    ui.platformViewRegistry.registerViewFactory(_viewType, (int viewId) {
      final video = html.VideoElement()
        ..controls = true
        ..autoplay = true
        ..setAttribute('playsinline', 'true')
        ..style.width = '100%'
        ..style.height = '100%'
        ..style.backgroundColor = '#000000'
        ..style.objectFit = 'contain';
      _video = video;
      video.onPlaying.listen((_) => _intentos = 0);
      video.onError.listen((_) => _mostrarError());
      _iniciar(video);
      return video;
    });
  }

  void _mostrarError() {
    if (mounted) {
      setState(() => _error = 'No se pudo reproducir este canal.');
    }
  }

  void _iniciar(html.VideoElement video) {
    try {
      final esHls = Uri.tryParse(widget.url)?.path.toLowerCase().endsWith('.m3u8') ?? false;
      if (esHls && globalContext.hasProperty('Hls'.toJS).toDart && _hlsIsSupported()) {
        final hls = _hlsConstructor.callAsConstructor<_HlsInstance>();
        _hls = hls;
        hls.on('hlsError', ((JSObject event, JSObject data) {
          final fatal = data.getProperty<JSBoolean>('fatal'.toJS).toDart;
          if (!fatal || !mounted || _hls != hls) return;
          final tipo = data.getProperty<JSString>('type'.toJS).toDart;
          if (_intentos >= 3) {
            _mostrarError();
            return;
          }
          _intentos++;
          _reintento?.cancel();
          _reintento = Timer(Duration(seconds: _intentos * 2), () {
            if (!mounted || _hls != hls) return;
            if (tipo == 'mediaError') {
              hls.recoverMediaError();
            } else if (tipo == 'networkError') {
              hls.startLoad();
            } else {
              _mostrarError();
            }
          });
        }).toJS);
        hls.on('hlsManifestParsed', ((JSObject event, JSObject data) {
          _reproducir(video);
        }).toJS);
        hls.attachMedia(video);
        hls.loadSource(widget.url);
      } else {
        if (esHls && video.canPlayType('application/vnd.apple.mpegurl').isEmpty) {
          _mostrarError();
          return;
        }
        video.src = widget.url;
        _reproducir(video);
      }
    } catch (_) {
      _mostrarError();
    }
  }

  void _reproducir(html.VideoElement video) {
    // El navegador puede exigir que la persona pulse reproducir.
    video.play().catchError((_) {});
  }

  void _reintentar() {
    _reintento?.cancel();
    _hls?.destroy();
    _hls = null;
    _intentos = 0;
    setState(() => _error = null);
    final video = _video;
    if (video != null) _iniciar(video);
  }

  @override
  void dispose() {
    _reintento?.cancel();
    _hls?.destroy();
    _hls = null;
    _video?.pause();
    _video?.removeAttribute('src');
    _video?.load();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(fit: StackFit.expand, children: [
    HtmlElementView(viewType: _viewType),
    if (_error != null)
      ColoredBox(color: Colors.black, child: Center(child: Column(
        mainAxisSize: MainAxisSize.min, children: [
          Text(_error!, textAlign: TextAlign.center),
          TextButton(onPressed: _reintentar, child: const Text('Reintentar')),
        ],
      ))),
  ]);
}
