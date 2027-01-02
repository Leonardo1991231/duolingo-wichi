import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:url_launcher/url_launcher.dart';
import '../widgets/media/visor_canales.dart';

class PantallaWichiMediaPlayer extends StatefulWidget {
  const PantallaWichiMediaPlayer({super.key});

  @override
  State<PantallaWichiMediaPlayer> createState() =>
      _PantallaWichiMediaPlayerState();
}

class _PantallaWichiMediaPlayerState extends State<PantallaWichiMediaPlayer>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;
  late final AudioPlayer _audio;

  String? _radioActual;
  String? _radioNombre;
  bool _cargandoAudio = false;
  bool _radioPausada = false;
  double _volumen = 1;
  int _solicitudAudio = 0;
  late final Stream<QuerySnapshot<Map<String, dynamic>>> _radios;
  late final Stream<QuerySnapshot<Map<String, dynamic>>> _televisiones;
  List<QueryDocumentSnapshot<Map<String, dynamic>>> _listaRadios = [];


  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 2, vsync: this);
    _radios = _medios('radio');
    _televisiones = _medios('tv');
    _audio = AudioPlayer();
    _audio.setVolume(_volumen);
  }

  @override
  void dispose() {
    _tabs.dispose();
    _audio.dispose();
    super.dispose();
  }

  CollectionReference<Map<String, dynamic>> get _catalogo =>
      FirebaseFirestore.instance.collection('media_catalogo');

  Stream<QuerySnapshot<Map<String, dynamic>>> _medios(String tipo) {
    return _catalogo
        .where('tipo', isEqualTo: tipo)
        .where('estado', isEqualTo: 'publicado')
        .snapshots();
  }

  Future<void> _reproducirRadio(String id, String nombre, String url) async {
    if (!url.startsWith('https://')) {
      _mensaje('La dirección de esta emisora no es HTTPS.');
      return;
    }

    final solicitud = ++_solicitudAudio;
    try {
      setState(() {
        _cargandoAudio = true;
        _radioActual = id;
        _radioNombre = nombre;
        _radioPausada = false;
      });

      await _audio.stop();
      if (!mounted || solicitud != _solicitudAudio) return;
      await _audio.play(UrlSource(url));
    } catch (e) {
      if (solicitud == _solicitudAudio) _mensaje('No se pudo iniciar la transmisión. Verificá el enlace.');
    } finally {
      if (mounted && solicitud == _solicitudAudio) {
        setState(() => _cargandoAudio = false);
      }
    }
  }

  Future<void> _pausarRadio() async {
    await _audio.pause();
    if (mounted) setState(() => _radioPausada = true);
  }

  Future<void> _reanudarRadio() async {
    await _audio.resume();
    if (mounted) setState(() => _radioPausada = false);
  }

  Future<void> _detenerRadio() async {
    _solicitudAudio++;
    await _audio.stop();
    if (mounted) {
      setState(() {
        _radioActual = null;
        _radioNombre = null;
        _radioPausada = false;
      });
    }
  }

  void _cambiarRadio(int paso) {
    final indice = _listaRadios.indexWhere((d) => d.id == _radioActual);
    if (indice < 0 || _listaRadios.length < 2) return;
    final doc = _listaRadios[(indice + paso) % _listaRadios.length];
    final data = doc.data();
    _reproducirRadio(doc.id, data['nombre']?.toString() ?? 'Radio',
        data['streamUrl']?.toString() ?? '');
  }

  void _mensaje(String texto) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(texto)));
  }

  Widget _estadoVacio(String texto) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.sensors_off, size: 54),
            const SizedBox(height: 12),
            Text(texto, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }

  Widget _listaMedios(String tipo) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: tipo == 'radio' ? _radios : _televisiones,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _estadoVacio(
            'No se pudo consultar el catálogo. Revisá la conexión y los permisos.',
          );
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final documentos = snapshot.data?.docs.toList() ?? [];

        documentos.sort((a, b) {
          final ordenA = (a.data()['orden'] as num?)?.toInt() ?? 999;
          final ordenB = (b.data()['orden'] as num?)?.toInt() ?? 999;
          return ordenA.compareTo(ordenB);
        });

        if (tipo == 'radio') {
          _listaRadios = documentos.where((d) =>
            (d.data()['streamUrl']?.toString() ?? '').startsWith('https://')).toList();
        }
        if (documentos.isEmpty) {
          return _estadoVacio(
            tipo == 'radio'
                ? 'Todavía no hay emisoras publicadas.'
                : 'Todavía no hay canales de televisión publicados.',
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(12),
          itemCount: documentos.length,
          itemBuilder: (context, index) {
            final documento = documentos[index];
            final data = documento.data();

            final nombre = data['nombre']?.toString() ?? 'Sin nombre';
            final localidad = data['localidad']?.toString() ?? '';
            final frecuencia = data['frecuencia']?.toString() ?? '';
            final descripcion = data['descripcion']?.toString() ?? '';
            final url = data['streamUrl']?.toString() ?? '';
            final paginaUrl = data['paginaUrl']?.toString() ?? '';
            final imagen = data['imagenUrl']?.toString() ?? '';

            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              clipBehavior: Clip.antiAlias,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (imagen.startsWith('https://'))
                    Image.network(
                      imagen,
                      height: 145,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                    ),
                  ListTile(
                    leading: Icon(
                      tipo == 'radio' ? Icons.radio : Icons.live_tv,
                      size: 34,
                    ),
                    title: Text(
                      nombre,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text(
                      [
                        if (localidad.isNotEmpty) localidad,
                        if (frecuencia.isNotEmpty) frecuencia,
                        if (descripcion.isNotEmpty) descripcion,
                      ].join(' · '),
                    ),
                  ),
                  if (tipo == 'radio')
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          if (url.isNotEmpty)
                            FilledButton.icon(
                              onPressed: () => _reproducirRadio(
                                documento.id,
                                nombre,
                                url,
                              ),
                              icon: const Icon(Icons.play_arrow),
                              label: const Text('Escuchar'),
                            ),
                          if (paginaUrl.isNotEmpty)
                            OutlinedButton.icon(
                              onPressed: () => _abrirPagina(paginaUrl),
                              icon: const Icon(Icons.open_in_new),
                              label: const Text('Abrir emisora'),
                            ),
                          if (_radioActual == documento.id) ...[
                            IconButton(
                              tooltip: _radioPausada ? 'Reanudar' : 'Pausar',
                              onPressed: _radioPausada
                                  ? _reanudarRadio
                                  : _pausarRadio,
                              icon: Icon(
                                _radioPausada ? Icons.play_arrow : Icons.pause,
                              ),
                            ),
                            IconButton(
                              tooltip: 'Detener',
                              onPressed: _detenerRadio,
                              icon: const Icon(Icons.stop),
                            ),
                          ],
                        ],
                      ),
                    )
                  else
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          if (url.isNotEmpty)
                            FilledButton.icon(
                              onPressed: () => _abrirTelevision(documentos, index),
                              icon: const Icon(Icons.play_circle),
                              label: const Text('Ver canal'),
                            ),
                          if (paginaUrl.isNotEmpty)
                            OutlinedButton.icon(
                              onPressed: () => _abrirPagina(paginaUrl),
                              icon: const Icon(Icons.open_in_new),
                              label: const Text('Abrir canal'),
                            ),
                        ],
                      ),
                    )
                ],
              ),
            );
          },
        );
      },
    );
  }


  Future<void> _abrirPagina(String url) async {
    if (!url.startsWith('https://')) {
      _mensaje('La dirección de esta página no es HTTPS.');
      return;
    }

    final uri = Uri.tryParse(url);
    if (uri == null) {
      _mensaje('La dirección de la página no es válida.');
      return;
    }

    try {
      final abierto = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );

      if (!abierto) {
        _mensaje('No se pudo abrir la página.');
      }
    } catch (_) {
      _mensaje('Ocurrió un error al abrir la página.');
    }
  }
  Future<void> _abrirTelevision(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> documentos, int indice,
  ) async {
    final url = documentos[indice].data()['streamUrl']?.toString() ?? '';
    if (!url.startsWith('https://')) {
      _mensaje('La dirección del canal no es HTTPS.');
      return;
    }

    await _audio.pause();
    if (mounted) setState(() => _radioPausada = true);

    if (!mounted) return;

    Navigator.of(
      context,
      rootNavigator: !kIsWeb && (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS),
    ).push(
      MaterialPageRoute(
        builder: (_) => VisorCanales(
          canales: documentos.map((d) => CanalTV(
            d.data()['nombre']?.toString() ?? 'Canal',
            d.data()['streamUrl']?.toString() ?? '',
          )).toList(),
          indiceInicial: indice,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('WICHI MEDIA PLAYER'),
        centerTitle: true,
        bottom: TabBar(
          controller: _tabs,
          tabs: const [
            Tab(icon: Icon(Icons.radio), text: 'RADIOS'),
            Tab(icon: Icon(Icons.live_tv), text: 'TELEVISIÓN'),
          ],
        ),
      ),
      body: Column(
        children: [
          if (_radioActual != null)
            Card(
              margin: const EdgeInsets.all(10),
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Column(
                  children: [
                    Text(
                      'REPRODUCIENDO: ${_radioNombre ?? ''}',
                      textAlign: TextAlign.center,
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        IconButton(tooltip: 'Radio anterior',
                          onPressed: _listaRadios.length > 1 ? () => _cambiarRadio(-1) : null,
                          icon: const Icon(Icons.skip_previous)),
                        IconButton(tooltip: _radioPausada ? 'Reanudar' : 'Pausar',
                          onPressed: _radioPausada ? _reanudarRadio : _pausarRadio,
                          icon: Icon(_radioPausada ? Icons.play_arrow : Icons.pause)),
                        IconButton(tooltip: 'Radio siguiente',
                          onPressed: _listaRadios.length > 1 ? () => _cambiarRadio(1) : null,
                          icon: const Icon(Icons.skip_next)),
                        IconButton(tooltip: 'Detener', onPressed: _detenerRadio,
                          icon: const Icon(Icons.stop)),
                      ],
                    ),
                    Row(
                      children: [
                        const Icon(Icons.volume_down),
                        Expanded(
                          child: Slider(
                            value: _volumen,
                            onChanged: (valor) {
                              setState(() => _volumen = valor);
                              _audio.setVolume(valor);
                            },
                          ),
                        ),
                        const Icon(Icons.volume_up),
                      ],
                    ),
                    if (_cargandoAudio) const LinearProgressIndicator(),
                  ],
                ),
              ),
            ),
          Expanded(
            child: TabBarView(
              controller: _tabs,
              children: [_listaMedios('radio'), _listaMedios('tv')],
            ),
          ),
        ],
      ),
    );
  }
}



