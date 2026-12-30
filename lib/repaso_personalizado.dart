import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'quiz_data.dart';

/// Guarda las preguntas que conviene volver a practicar en este dispositivo.
class RepasoPersonalizado {
  final String? usuarioId;

  const RepasoPersonalizado({required this.usuarioId});

  factory RepasoPersonalizado.actual() =>
      RepasoPersonalizado(usuarioId: FirebaseAuth.instance.currentUser?.uid);

  static Future<void> _cola = Future<void>.value();

  String get _clave => 'wichi.repaso.v1.${usuarioId ?? 'invitado'}';

  static String identificar(Question pregunta) => jsonEncode([
    pregunta.questionText,
    pregunta.instruction,
    pregunta.correctAnswer,
  ]);

  Future<void> registrar(Question pregunta, {required bool correcta}) {
    final clave = _clave;
    final id = identificar(pregunta);
    final tarea = _cola.then((_) async {
      final preferencias = await SharedPreferences.getInstance();
      final pendientes = (preferencias.getStringList(clave) ?? <String>[])
          .toSet();
      if (correcta) {
        pendientes.remove(id);
      } else {
        pendientes.add(id);
      }
      await preferencias.setStringList(clave, pendientes.toList());
    });
    _cola = tarea.catchError((Object error) {
      debugPrint('No se pudo guardar el repaso: $error');
    });
    return _cola;
  }

  Future<List<Question>> cargar() async {
    await _cola;
    final preferencias = await SharedPreferences.getInstance();
    final pendientes = (preferencias.getStringList(_clave) ?? <String>[])
        .toSet();
    return [
      for (final pregunta in [...wichiQuestions, ...animalesQuestions])
        if (pendientes.contains(identificar(pregunta))) pregunta,
    ];
  }
}
