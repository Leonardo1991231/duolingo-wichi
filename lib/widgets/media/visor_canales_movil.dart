import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, TargetPlatform, visibleForTesting;

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:video_player/video_player.dart';

/// Visor móvil que conserva el controlador al cambiar de tamaño.
class VisorCanalesMovil extends StatefulWidget {
  const VisorCanalesMovil({
    super.key,
    required this.canales,
    required this.indiceInicial,
    this.crearControlador,
  });

  final List<({String nombre, String url})> canales;
  final int indiceInicial;

  @visibleForTesting
  final VideoPlayerController Function(Uri)? crearControlador;

  @override
  State<VisorCanalesMovil> createState() => _VisorCanalesMovilState();
}

class _VisorCanalesMovilState extends State<VisorCanalesMovil> {
  late int _indice;
  VideoPlayerController? _controlador;
  Timer? _temporizador;
  bool _completa = false;
  bool _controles = true;
  bool _ajustando = false;
  String? _error;
  int _generacion = 0;

  @override
  void initState() {
    super.initState();
    _indice = widget.indiceInicial;
    _iniciarCanal(_indice);
  }

  bool _disponible(int indice) =>
      Uri.tryParse(widget.canales[indice].url)?.scheme == 'https';

  Future<void> _iniciarCanal(int indice) async {
    final generacion = ++_generacion;
    final anterior = _controlador;
    anterior?.removeListener(_actualizar);
    _controlador = null;
    if (anterior != null) unawaited(anterior.dispose());

    setState(() {
      _indice = indice;
      _error = null;
    });
    _mostrarControles();
    if (!_disponible(indice)) {
      setState(() => _error = 'La dirección del canal no es HTTPS.');
      return;
    }

    final uri = Uri.parse(widget.canales[indice].url);
    final actual =
        widget.crearControlador?.call(uri) ??
        VideoPlayerController.networkUrl(uri);
    _controlador = actual;
    try {
      await actual.initialize().timeout(const Duration(seconds: 30));
      if (!mounted || generacion != _generacion) return;
      actual.addListener(_actualizar);
      await actual.play();
      if (mounted && generacion == _generacion) setState(() {});
    } catch (_) {
      if (mounted && generacion == _generacion) {
        setState(() => _error = 'No se pudo reproducir este canal.');
      }
    }
  }

  void _actualizar() {
    if (!mounted) return;
    final valor = _controlador?.value;
    if (valor?.hasError ?? false) {
      _temporizador?.cancel();
      setState(() => _error = 'Se interrumpió la transmisión.');
    } else {
      setState(() {});
    }
  }

  int? _canalEnDireccion(int paso) {
    final total = widget.canales.length;
    for (var i = 1; i < total; i++) {
      final candidato = (_indice + paso * i) % total;
      if (_disponible(candidato)) return candidato;
    }
    return null;
  }

  void _cambiarCanal(int paso) {
    final candidato = _canalEnDireccion(paso);
    if (candidato != null) _iniciarCanal(candidato);
  }

  void _mostrarControles() {
    _temporizador?.cancel();
    if (!_controles) setState(() => _controles = true);
    _temporizador = Timer(const Duration(seconds: 4), () {
      if (mounted && _error == null) setState(() => _controles = false);
    });
  }

  Future<void> _restaurar({required bool liberar}) async {
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      await SystemChrome.setEnabledSystemUIMode(
        SystemUiMode.manual,
        overlays: SystemUiOverlay.values,
      );
    } else {
      await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    }
    await SystemChrome.setPreferredOrientations(
      liberar ? [] : [DeviceOrientation.portraitUp],
    );
  }

  Future<void> _alternarPantalla() async {
    if (_ajustando) return;
    _ajustando = true;
    final entrar = !_completa;
    try {
      if (entrar) {
        await SystemChrome.setPreferredOrientations([
          DeviceOrientation.landscapeLeft,
          DeviceOrientation.landscapeRight,
        ]);
        if (defaultTargetPlatform == TargetPlatform.iOS) {
          await SystemChrome.setEnabledSystemUIMode(
            SystemUiMode.manual,
            overlays: [],
          );
        } else {
          await SystemChrome.setEnabledSystemUIMode(
            SystemUiMode.immersiveSticky,
          );
        }
      } else {
        await _restaurar(liberar: false);
      }
      if (!mounted) {
        await _restaurar(liberar: true);
        return;
      }
      setState(() => _completa = entrar);
      _mostrarControles();
    } catch (_) {
      await _restaurar(liberar: true);
      if (mounted) {
        setState(() => _completa = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No se pudo cambiar la pantalla.')),
        );
      }
    } finally {
      _ajustando = false;
    }
  }

  @override
  void dispose() {
    _generacion++;
    _temporizador?.cancel();
    if (_completa || _ajustando) unawaited(_restaurar(liberar: true));
    _controlador?.removeListener(_actualizar);
    final controlador = _controlador;
    if (controlador != null) unawaited(controlador.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final canal = widget.canales[_indice];
    final controlador = _controlador;
    final listo = controlador != null && controlador.value.isInitialized;
    final hayAnterior = _canalEnDireccion(-1) != null;
    final haySiguiente = _canalEnDireccion(1) != null;

    return PopScope(
      canPop: !_completa,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && _completa) _alternarPantalla();
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        appBar: _completa ? null : AppBar(title: Text(canal.nombre)),
        body: SafeArea(
          top: !_completa,
          bottom: !_completa,
          left: !_completa,
          right: !_completa,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final ancho = constraints.maxWidth;
              final alto = constraints.maxHeight;
              final anchoVideo = math.min(ancho, alto * 16 / 9);
              final altoVideo = anchoVideo * 9 / 16;
              final rect = _completa
                  ? Rect.fromLTWH(0, 0, ancho, alto)
                  : Rect.fromLTWH(
                      (ancho - anchoVideo) / 2,
                      (alto - altoVideo) / 2,
                      anchoVideo,
                      altoVideo,
                    );
              return Stack(
                children: [
                  Positioned.fromRect(
                    rect: rect,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: _mostrarControles,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          const ColoredBox(color: Colors.black),
                          if (listo)
                            Center(
                              child: AspectRatio(
                                aspectRatio: controlador.value.aspectRatio > 0
                                    ? controlador.value.aspectRatio
                                    : 16 / 9,
                                child: VideoPlayer(controlador),
                              ),
                            ),
                          if (_error == null &&
                              (!listo || controlador.value.isBuffering))
                            const IgnorePointer(
                              child: Center(child: CircularProgressIndicator()),
                            ),
                          if (_error != null)
                            Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    _error!,
                                    style: const TextStyle(color: Colors.white),
                                  ),
                                  TextButton(
                                    onPressed: () => _iniciarCanal(_indice),
                                    child: const Text('Reintentar'),
                                  ),
                                ],
                              ),
                            ),
                          if (_controles || _error != null)
                            Positioned(
                              left: 0,
                              right: 0,
                              bottom: 0,
                              child: SafeArea(
                                top: false,
                                child: Material(
                                  color: Colors.black54,
                                  child: Row(
                                    children: [
                                      IconButton(
                                        tooltip: 'Canal anterior',
                                        onPressed: hayAnterior
                                            ? () => _cambiarCanal(-1)
                                            : null,
                                        icon: const Icon(
                                          Icons.skip_previous,
                                          color: Colors.white,
                                        ),
                                      ),
                                      if (listo)
                                        IconButton(
                                          tooltip: controlador.value.isPlaying
                                              ? 'Pausar'
                                              : 'Reproducir',
                                          onPressed: () {
                                            if (controlador.value.isPlaying) {
                                              controlador.pause();
                                            } else {
                                              controlador.play();
                                            }
                                            _mostrarControles();
                                          },
                                          icon: Icon(
                                            controlador.value.isPlaying
                                                ? Icons.pause
                                                : Icons.play_arrow,
                                            color: Colors.white,
                                          ),
                                        ),
                                      Expanded(
                                        child: Text(
                                          canal.nombre,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            color: Colors.white,
                                          ),
                                        ),
                                      ),
                                      IconButton(
                                        tooltip: 'Canal siguiente',
                                        onPressed: haySiguiente
                                            ? () => _cambiarCanal(1)
                                            : null,
                                        icon: const Icon(
                                          Icons.skip_next,
                                          color: Colors.white,
                                        ),
                                      ),
                                      IconButton(
                                        tooltip: _completa
                                            ? 'Salir de pantalla completa'
                                            : 'Pantalla completa',
                                        onPressed: _alternarPantalla,
                                        icon: Icon(
                                          _completa
                                              ? Icons.fullscreen_exit
                                              : Icons.fullscreen,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
