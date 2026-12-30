import 'package:flutter_test/flutter_test.dart';
import 'package:duolingo_wichi/answer_matching.dart';

void main() {
  test('acepta cada traducción alternativa', () {
    expect(respuestaAceptada('Hola', 'Hola / Buenos días'), isTrue);
    expect(respuestaAceptada(' buenos días ', 'Hola / Buenos días'), isTrue);
    expect(
      respuestaAceptada('Hola / Buenos días', 'Hola / Buenos días'),
      isTrue,
    );
    expect(
      respuestaAceptada('Hola Buenos días', 'Hola / Buenos días'),
      isFalse,
    );
  });

  test('normaliza espacios y mayúsculas', () {
    expect(respuestaAceptada('  BUENOS   DÍAS ', 'Hola / Buenos días'), isTrue);
    expect(respuestaAceptada('', 'Hola'), isFalse);
    expect(respuestaAceptada('Agua', 'Hola / Buenos días'), isFalse);
  });
}
