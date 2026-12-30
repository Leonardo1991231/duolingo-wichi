import 'quiz_data.dart';

/// Reutiliza preguntas existentes sin introducir traducciones nuevas.
List<Question> crearRepaso() {
  return [...wichiQuestions, ...animalesQuestions]..shuffle();
}
