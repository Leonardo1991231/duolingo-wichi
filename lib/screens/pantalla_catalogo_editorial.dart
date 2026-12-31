import 'dart:convert';

import 'package:audioplayers/audioplayers.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:video_player/video_player.dart';

class PantallaCatalogoEditorial extends StatefulWidget {
  const PantallaCatalogoEditorial({super.key});

  @override
  State<PantallaCatalogoEditorial> createState() =>
      _PantallaCatalogoEditorialState();
}

class _PantallaCatalogoEditorialState extends State<PantallaCatalogoEditorial> {
  late final Future<List<Map<String, dynamic>>> _catalogo = _cargar();
  final _audio = AudioPlayer();
  String _busqueda = '';

  String _clave(Map<String, dynamic> item) {
    String normalizar(dynamic value) =>
        (value ?? '').toString().trim().toLowerCase();

    return [
      normalizar(item['wichi']),
      normalizar(item['castellano']),
      normalizar(item['variante']),
    ].join('|');
  }

  Future<List<Map<String, dynamic>>> _cargar() async {
    // Primero carga el cat?logo local, que contiene los archivos publicados
    // mediante el editor de GitHub.
    final data = jsonDecode(
      await rootBundle.loadString('assets/editorial/catalogo.json'),
    );

    if (data is! List) {
      throw const FormatException('El cat?logo local no contiene una lista.');
    }

    final combinados = <String, Map<String, dynamic>>{};

    for (final entrada in data) {
      if (entrada is! Map) continue;

      final local = Map<String, dynamic>.from(entrada);
      final clave = _clave(local);

      if (clave != '||') {
        combinados[clave] = local;
      }
    }

    // Firestore complementa el cat?logo local.
    // Si una palabra existe en ambas fuentes, prevalecen los datos del panel,
    // pero se conservan los medios locales cuando el panel no tiene esos medios.
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('catalogo_editorial')
          .where('estado', isEqualTo: 'publicado')
          .get();

      for (final doc in snapshot.docs) {
        final remoto = <String, dynamic>{'id': doc.id, ...doc.data()};

        final clave = _clave(remoto);
        if (clave == '||') continue;

        final local = combinados[clave];

        if (local == null) {
          combinados[clave] = remoto;
          continue;
        }

        final fusionado = <String, dynamic>{...local, ...remoto};

        for (final campo in ['imagen', 'audio', 'video']) {
          final medioRemoto = remoto[campo];
          final medioLocal = local[campo];

          final remotoVacio =
              medioRemoto == null ||
              (medioRemoto is String && medioRemoto.trim().isEmpty) ||
              (medioRemoto is Map && medioRemoto.isEmpty);

          if (remotoVacio && medioLocal != null) {
            fusionado[campo] = medioLocal;
          }
        }

        combinados[clave] = fusionado;
      }
    } catch (error) {
      // Si Firestore no responde, el cat?logo local sigue disponible.
      debugPrint('No se pudo consultar Firestore: $error');
    }

    final resultado = combinados.values.toList();

    resultado.sort(
      (a, b) => (a['wichi'] ?? '').toString().toLowerCase().compareTo(
        (b['wichi'] ?? '').toString().toLowerCase(),
      ),
    );

    return resultado;
  }

  @override
  void dispose() {
    _audio.dispose();
    super.dispose();
  }

  String? _asset(dynamic medio) =>
      medio is Map ? medio['asset'] as String? : null;
  String? _url(dynamic medio) => medio is Map ? medio['url'] as String? : null;

  Future<void> _reproducir(dynamic medio) async {
    try {
      final asset = _asset(medio);
      final url = _url(medio);
      if (asset != null && asset.startsWith('assets/')) {
        await _audio.play(AssetSource(asset.substring(7)));
      } else if (url != null) {
        await _audio.play(UrlSource(url));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No se pudo reproducir el audio.')),
        );
      }
    }
  }

  void _video(dynamic medio) {
    final asset = _asset(medio);
    final url = _url(medio);
    if (asset == null && url == null) return;
    final uri = url == null ? null : Uri.tryParse(url);
    if (uri != null &&
        (uri.host == 'youtu.be' || uri.host.endsWith('youtube.com'))) {
      launchUrl(uri, mode: LaunchMode.externalApplication);
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _VideoEditorial(asset: asset, url: url),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Catálogo editorial')),
    body: Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: TextField(
            decoration: const InputDecoration(
              labelText: 'Buscar palabra',
              prefixIcon: Icon(Icons.search),
              border: OutlineInputBorder(),
            ),
            onChanged: (value) =>
                setState(() => _busqueda = value.trim().toLowerCase()),
          ),
        ),
        Expanded(
          child: FutureBuilder<List<Map<String, dynamic>>>(
            future: _catalogo,
            builder: (context, snapshot) {
              if (snapshot.hasError)
                return const Center(
                  child: Text('No se pudo cargar el catálogo.'),
                );
              if (!snapshot.hasData)
                return const Center(child: CircularProgressIndicator());
              final items = snapshot.data!
                  .where(
                    (x) => '${x['wichi']} ${x['castellano']}'
                        .toLowerCase()
                        .contains(_busqueda),
                  )
                  .toList();
              if (items.isEmpty)
                return const Center(
                  child: Text('No hay palabras para mostrar.'),
                );
              return ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                itemCount: items.length,
                itemBuilder: (context, index) {
                  final item = items[index];
                  final imageAsset = _asset(item['imagen']);
                  final imageUrl = _url(item['imagen']);
                  return Card(
                    clipBehavior: Clip.antiAlias,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (imageAsset != null)
                            Image.asset(
                              imageAsset,
                              height: 160,
                              fit: BoxFit.contain,
                              errorBuilder: (_, __, ___) =>
                                  const Text('Imagen no disponible.'),
                            ),
                          if (imageUrl != null)
                            Image.network(
                              imageUrl,
                              height: 160,
                              fit: BoxFit.contain,
                              errorBuilder: (_, __, ___) =>
                                  const Text('Imagen no disponible.'),
                            ),
                          Text(
                            item['wichi'] as String? ?? '',
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          Text(item['castellano'] as String? ?? ''),
                          if ((item['descripcion'] as String? ?? '').isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Text(item['descripcion'] as String),
                            ),
                          Wrap(
                            spacing: 8,
                            children: [
                              if (item['audio'] != null)
                                TextButton.icon(
                                  onPressed: () => _reproducir(item['audio']),
                                  icon: const Icon(Icons.volume_up),
                                  label: const Text('Escuchar'),
                                ),
                              if (item['video'] != null)
                                TextButton.icon(
                                  onPressed: () => _video(item['video']),
                                  icon: const Icon(Icons.play_circle),
                                  label: const Text('Ver video'),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    ),
  );
}

class _VideoEditorial extends StatefulWidget {
  const _VideoEditorial({this.asset, this.url});
  final String? asset;
  final String? url;

  @override
  State<_VideoEditorial> createState() => _VideoEditorialState();
}

class _VideoEditorialState extends State<_VideoEditorial> {
  VideoPlayerController? _controller;
  bool _error = false;

  @override
  void initState() {
    super.initState();
    try {
      final controller = widget.asset != null
          ? VideoPlayerController.asset(widget.asset!)
          : VideoPlayerController.networkUrl(Uri.parse(widget.url!));
      _controller = controller;
      controller
          .initialize()
          .then((_) {
            if (mounted) setState(() {});
          })
          .catchError((Object _) {
            if (mounted) setState(() => _error = true);
          });
    } catch (_) {
      _error = true;
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = _controller;
    return Scaffold(
      appBar: AppBar(title: const Text('Video educativo')),
      body: Center(
        child: _error
            ? const Text('No se pudo abrir el video.')
            : c == null || !c.value.isInitialized
            ? const CircularProgressIndicator()
            : Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AspectRatio(
                    aspectRatio: c.value.aspectRatio,
                    child: VideoPlayer(c),
                  ),
                  ValueListenableBuilder<VideoPlayerValue>(
                    valueListenable: c,
                    builder: (_, value, __) => IconButton(
                      onPressed: () => value.isPlaying ? c.pause() : c.play(),
                      icon: Icon(
                        value.isPlaying
                            ? Icons.pause_circle
                            : Icons.play_circle,
                        size: 44,
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
