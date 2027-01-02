import 'dart:convert';
import 'dart:async';

import '../quiz_data.dart';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

/// Published presentation and learning content. An unavailable service leaves
/// the bundled experience intact.
class ExperienciaApp extends ChangeNotifier {
  ExperienciaApp._();
  static final instancia = ExperienciaApp._();

  Map<String, dynamic>? _datos;
  Map<String, dynamic>? get datos => _datos;
  bool get personalizada => _datos != null;
  StreamSubscription<dynamic>? _publicacion;

  void escuchar() {
    FirebaseAuth.instance.authStateChanges().listen((_) {
      _publicacion?.cancel();
      _publicacion = FirebaseFirestore.instance
          .collection('experiencia_app')
          .doc('publicado')
          .snapshots()
          .listen(
            (doc) {
              final json = doc.data()?['json'];
              if (json is! String) return;
              try {
                final decoded = jsonDecode(json);
                if (decoded is! Map<String, dynamic> || decoded['version'] != 1)
                  return;
                final menus = listaDe(decoded['menus']);
                final visibles = menus
                    .where((m) => m['visible'] != false)
                    .toList();
                final paginas = listaDe(decoded['paginas'])
                    .map((p) => 'pagina:${p['id']}')
                    .toSet();
                final destinos = <String>{
                  'inicio',
                  'aprender',
                  'jugar',
                  'comunidad',
                  'media',
                  'progreso',
                  ...paginas,
                };
                final ids = visibles.map((m) => m['destino']).toSet();
                if (visibles.length < 2 ||
                    ids.length != visibles.length ||
                    !ids.every(destinos.contains) ||
                    !visibles.any((m) => m['destino'] == 'inicio'))
                  return;
                _datos = decoded;
                notifyListeners();
              } on FormatException {
                // Keep the last valid publication.
              }
            },
            onError: (Object error) {
              debugPrint('No se pudo cargar la experiencia publicada: $error');
            },
          );
    });
  }

  static List<Map<String, dynamic>> listaDe(dynamic value) => value is List
      ? value.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList()
      : <Map<String, dynamic>>[];

  List<Map<String, dynamic>> get menus =>
      listaDe(_datos?['menus']).where((m) => m['visible'] != false).toList();

  Color get acento {
    final text = _datos?['acento']?.toString() ?? '';
    final hex = RegExp(r'^#[0-9a-fA-F]{6}$').hasMatch(text)
        ? int.tryParse(text.substring(1), radix: 16)
        : null;
    return Color(0xff000000 | (hex ?? 0x20c9b5));
  }

  static const iconos = <String, IconData>{
    'inicio': Icons.home_rounded,
    'libro': Icons.menu_book_rounded,
    'juego': Icons.sports_esports_rounded,
    'grupo': Icons.groups_rounded,
    'radio': Icons.radio,
    'progreso': Icons.donut_large_rounded,
    'estrella': Icons.star_rounded,
    'favorito': Icons.favorite_rounded,
    'musica': Icons.music_note_rounded,
    'video': Icons.videocam_rounded,
    'texto': Icons.article_rounded,
    'globo': Icons.public_rounded,
    'imagen': Icons.image_rounded,
    'ajustes': Icons.settings_rounded,
  };

  static IconData icono(dynamic nombre) =>
      iconos[nombre] ?? Icons.article_rounded;

  static List<Question> preguntasDe(dynamic value) {
    final result = <Question>[];
    for (final q in listaDe(value)) {
      final texto = (q['texto'] ?? '').toString().trim();
      final correcta = (q['correcta'] ?? '').toString().trim();
      final tipo = QuestionType.values.firstWhere(
        (t) => t.name == q['tipo'],
        orElse: () => QuestionType.multipleChoice,
      );
      final opciones = q['opciones'] is List
          ? (q['opciones'] as List).map((e) => e.toString()).toList()
          : <String>[];
      final palabras = q['palabras'] is List
          ? (q['palabras'] as List).map((e) => e.toString()).toList()
          : <String>[];
      if (texto.isEmpty || correcta.isEmpty) continue;
      if (tipo == QuestionType.wordBank
          ? palabras.isEmpty
          : !opciones.contains(correcta))
        continue;
      result.add(
        Question(
          instruction: (q['instruccion'] ?? 'Seleccioná la respuesta')
              .toString(),
          questionText: texto,
          audioUrl: (q['audioUrl'] ?? '').toString(),
          options: opciones,
          correctAnswer: correcta,
          type: tipo,
          wordBank: palabras,
        ),
      );
    }
    return result;
  }

  List<Map<String, dynamic>> get lecciones => listaDe(_datos?['lecciones']);
  List<Map<String, dynamic>> get juegos => listaDe(_datos?['juegos']);
  List<Map<String, dynamic>> get paginas => listaDe(_datos?['paginas']);
}
