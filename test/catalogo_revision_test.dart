import 'package:duolingo_wichi/answer_matching.dart';
import 'package:duolingo_wichi/quiz_data.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final pregunta in [...wichiQuestions, ...animalesQuestions]) {
    test('respuestas disponibles para ${pregunta.instruction} ${pregunta.questionText}', () {
      if (pregunta.type == QuestionType.wordBank) {
        for (final alternativa in pregunta.correctAnswer.split('/')) {
          final disponibles = List<String>.from(pregunta.wordBank);
          for (final palabra in alternativa.trim().split(RegExp(r'\s+'))) {
            expect(disponibles.remove(palabra), isTrue);
          }
          expect(respuestaAceptada(alternativa, pregunta.correctAnswer), isTrue);
        }
      } else {
        final correctas = pregunta.options.where(
          (opcion) => respuestaAceptada(opcion, pregunta.correctAnswer),
        );
        expect(correctas.length, 1);
      }
    });
  }
}
