import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'dart:async';

import 'pantalla_completa.dart';
import 'visor_canales_movil.dart';
import 'reproductor_tv.dart';

class CanalTV {
  final String nombre;
  final String url;
  const CanalTV(this.nombre, this.url);

  bool get disponible => Uri.tryParse(url)?.scheme == 'https';
}

class VisorCanales extends StatefulWidget {
  final List<CanalTV> canales;
  final int indiceInicial;

  const VisorCanales({super.key, required this.canales, required this.indiceInicial});

  @override
  State<VisorCanales> createState() => _VisorCanalesState();
}

class _VisorCanalesState extends State<VisorCanales> {
  late int _indice = widget.indiceInicial;
  bool _panoramica = false;
  StreamSubscription<bool>? _pantalla;

  @override
  void initState() {
    super.initState();
    _pantalla = cambiosPantallaCompleta.listen((activa) {
      if (mounted && !activa && _panoramica) {
        setState(() => _panoramica = false);
      }
    });
  }

  void _cambiar(int paso) {
    final total = widget.canales.length;
    for (var i = 1; i < total; i++) {
      final candidato = (_indice + paso * i) % total;
      if (widget.canales[candidato].disponible) {
        setState(() => _indice = candidato);
        return;
      }
    }
  }

  void _alternarPantalla() {
    setState(() => _panoramica = !_panoramica);
    cambiarPantallaCompleta(_panoramica).catchError((Object _) {
      // Si el navegador lo impide, se conserva la vista panorámica de la app.
    });
  }

  @override
  void dispose() {
    _pantalla?.cancel();
    if (_panoramica) cambiarPantallaCompleta(false).catchError((Object _) {});
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!kIsWeb && (defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS)) {
      return VisorCanalesMovil(
        canales: widget.canales
            .map((c) => (nombre: c.nombre, url: c.url))
            .toList(),
        indiceInicial: widget.indiceInicial,
      );
    }
    final canal = widget.canales[_indice];
    final hayOtros = widget.canales.where((c) => c.disponible).length > 1;
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: _panoramica ? null : AppBar(title: Text(canal.nombre)),
      body: SafeArea(
        child: Column(children: [
          Expanded(child: Center(child: AspectRatio(
            aspectRatio: 16 / 9,
            child: PantallaTelevision(key: ValueKey(_indice), nombre: canal.nombre, url: canal.url),
          ))),
          Text(canal.nombre, textAlign: TextAlign.center),
          Wrap(alignment: WrapAlignment.center, children: [
            IconButton(tooltip: 'Canal anterior',
              onPressed: hayOtros ? () => _cambiar(-1) : null,
              icon: const Icon(Icons.skip_previous)),
            IconButton(tooltip: _panoramica ? 'Salir de pantalla panorámica' : 'Pantalla panorámica',
              onPressed: _alternarPantalla,
              icon: Icon(_panoramica ? Icons.fullscreen_exit : Icons.fullscreen)),
            IconButton(tooltip: 'Canal siguiente',
              onPressed: hayOtros ? () => _cambiar(1) : null,
              icon: const Icon(Icons.skip_next)),
            if (_panoramica)
              TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cerrar TV')),
          ]),
        ]),
      ),
    );
  }
}
