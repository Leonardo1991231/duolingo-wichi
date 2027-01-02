import 'dart:async';

import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

class PantallaTelevision extends StatefulWidget {
  final String nombre;
  final String url;

  const PantallaTelevision({super.key, required this.nombre, required this.url});

  @override
  State<PantallaTelevision> createState() => _PantallaTelevisionState();
}

class _PantallaTelevisionState extends State<PantallaTelevision> {
  VideoPlayerController? _controller;
  String? _error;
  int _generacion = 0;

  @override
  void initState() {
    super.initState();
    _iniciar();
  }

  Future<void> _iniciar() async {
    final generacion = ++_generacion;
    final anterior = _controller;
    final actual = VideoPlayerController.networkUrl(Uri.parse(widget.url));
    _controller = actual;
    if (mounted) setState(() => _error = null);
    if (anterior != null) await anterior.dispose();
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
    final valor = _controller?.value;
    if (valor?.hasError ?? false) {
      setState(() => _error = 'Se interrumpió la transmisión.');
    } else {
      setState(() {});
    }
  }

  @override
  void dispose() {
    _generacion++;
    _controller?.removeListener(_actualizar);
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    if (_error != null) {
      return Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
        Text(_error!),
        TextButton(onPressed: _iniciar, child: const Text('Reintentar')),
      ]));
    }
    if (controller == null || !controller.value.isInitialized) {
      return const Center(child: CircularProgressIndicator());
    }
    return Center(child: AspectRatio(
      aspectRatio: controller.value.aspectRatio > 0 ? controller.value.aspectRatio : 16 / 9,
      child: Stack(fit: StackFit.expand, children: [
        VideoPlayer(controller),
        if (controller.value.isBuffering)
          const Center(child: CircularProgressIndicator()),
        Align(alignment: Alignment.bottomCenter, child: IconButton(
          tooltip: controller.value.isPlaying ? 'Pausar' : 'Reproducir',
          onPressed: () => controller.value.isPlaying ? controller.pause() : controller.play(),
          icon: Icon(controller.value.isPlaying ? Icons.pause_circle : Icons.play_circle,
            color: Colors.white, size: 38),
        )),
      ]),
    ));
  }
}
