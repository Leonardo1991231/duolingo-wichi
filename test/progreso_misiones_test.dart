import 'package:duolingo_wichi/quiz_data.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final original = Set<String>.from(PerfilUsuario.leccionesCompletadas);

  tearDown(() => PerfilUsuario.leccionesCompletadas = Set<String>.from(original));

  test('los juegos y repasos no cuentan como misiones', () {
    PerfilUsuario.leccionesCompletadas = {
      'Juego de memoria',
      'Repaso personalizado',
      'Módulo 1: Saludos',
    };
    expect(PerfilUsuario.misionesCompletadas, 1);
    PerfilUsuario.leccionesCompletadas.add('Módulo 2: Animales del Monte');
    expect(PerfilUsuario.misionesCompletadas, 2);
  });
}
