import 'package:duolingo_wichi/quiz_data.dart';
import 'package:duolingo_wichi/repaso_personalizado.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('guarda errores y los elimina al acertar', () async {
    const repaso = RepasoPersonalizado(usuarioId: null);
    final pregunta = wichiQuestions.first;
    await repaso.registrar(pregunta, correcta: false);
    expect(await repaso.cargar(), [pregunta]);
    await repaso.registrar(pregunta, correcta: true);
    expect(await repaso.cargar(), isEmpty);
  });

  test(
    'mantiene separados los perfiles y conserva el orden de escritura',
    () async {
      const primero = RepasoPersonalizado(usuarioId: 'primero');
      const segundo = RepasoPersonalizado(usuarioId: 'segundo');
      final pregunta = animalesQuestions.first;
      await Future.wait([
        primero.registrar(pregunta, correcta: false),
        primero.registrar(pregunta, correcta: true),
        segundo.registrar(pregunta, correcta: false),
      ]);
      expect(await primero.cargar(), isEmpty);
      expect(await segundo.cargar(), [pregunta]);
    },
  );
}
