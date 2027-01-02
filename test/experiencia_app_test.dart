import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:duolingo_wichi/services/experiencia_app.dart';
import 'package:duolingo_wichi/quiz_data.dart';

void main() {
  test('el contenido inicial del panel se puede abrir como preguntas', () {
    final data = jsonDecode(
      File('panel/experiencia_base.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    expect(data['version'], 1);
    for (final leccion in data['lecciones'] as List) {
      expect(ExperienciaApp.preguntasDe(leccion['preguntas']), isNotEmpty);
    }
    final preguntas = ExperienciaApp.preguntasDe([
      {
        'texto': 'Ordená',
        'tipo': 'wordBank',
        'correcta': 'Hola mundo',
        'palabras': ['Hola', 'mundo'],
      },
    ]);
    expect(preguntas.single.type, QuestionType.wordBank);
  });

  test('descarta preguntas incompletas', () {
    expect(
      ExperienciaApp.preguntasDe([
        {
          'texto': 'Pregunta',
          'correcta': 'A',
          'opciones': ['B'],
        },
      ]),
      isEmpty,
    );
  });
}
