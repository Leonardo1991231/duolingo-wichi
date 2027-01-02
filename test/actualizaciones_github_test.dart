import 'package:duolingo_wichi/services/actualizaciones_github.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('lee el código de compilación publicado', () {
    expect(
      codigoDelLanzamiento(
        'APK Android\n<!-- wichi-android-version-code:125 -->',
      ),
      125,
    );
  });

  test('ignora lanzamientos sin código válido', () {
    expect(codigoDelLanzamiento('Versión anterior'), isNull);
    expect(
      codigoDelLanzamiento('<!-- wichi-android-version-code:0 -->'),
      isNull,
    );
  });
}
