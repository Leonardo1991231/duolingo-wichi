import 'package:flutter/foundation.dart'
    show debugDefaultTargetPlatformOverride, TargetPlatform;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:video_player/video_player.dart';

import 'package:duolingo_wichi/widgets/media/visor_canales_movil.dart';

class ControladorPrueba extends VideoPlayerController {
  ControladorPrueba(Uri uri) : super.networkUrl(uri);

  bool liberado = false;
  bool reproduciendo = false;

  @override
  Future<void> initialize() async {}

  @override
  Future<void> play() async {
    reproduciendo = true;
  }

  @override
  Future<void> dispose() async {
    liberado = true;
    await super.dispose();
  }
}

void main() {
  testWidgets(
    'pantalla completa conserva el controlador y restaura orientación',
    (tester) async {
      final llamadas = <MethodCall>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          llamadas.add(call);
          return null;
        },
      );
      final controladores = <ControladorPrueba>[];
      await tester.pumpWidget(
        MaterialApp(
          home: VisorCanalesMovil(
            canales: const [
              (nombre: 'Uno', url: 'https://example.invalid/uno.m3u8'),
            ],
            indiceInicial: 0,
            crearControlador: (uri) {
              final controlador = ControladorPrueba(uri);
              controladores.add(controlador);
              return controlador;
            },
          ),
        ),
      );
      await tester.pump();
      await tester.tap(find.byTooltip('Pantalla completa'));
      await tester.pump();
      expect(find.byTooltip('Salir de pantalla completa'), findsOneWidget);
      expect(controladores.length, 1);
      expect(controladores.single.liberado, isFalse);
      expect(
        llamadas.any(
          (c) =>
              c.method == 'SystemChrome.setPreferredOrientations' &&
              (c.arguments as List).contains('DeviceOrientation.landscapeLeft'),
        ),
        isTrue,
      );

      await tester.pump(const Duration(seconds: 4));
      expect(find.byTooltip('Salir de pantalla completa'), findsNothing);
      await tester.tapAt(const Offset(400, 300));
      await tester.pump();
      expect(find.byTooltip('Salir de pantalla completa'), findsOneWidget);
      await tester.tap(find.byTooltip('Salir de pantalla completa'));
      await tester.pump();
      expect(find.byTooltip('Pantalla completa'), findsOneWidget);
      expect(controladores.length, 1);
      expect(
        llamadas.any(
          (c) =>
              c.method == 'SystemChrome.setPreferredOrientations' &&
              (c.arguments as List).contains('DeviceOrientation.portraitUp'),
        ),
        isTrue,
      );
      await tester.pumpWidget(const SizedBox.shrink());
      expect(controladores.single.liberado, isTrue);
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      );
    },
  );

  testWidgets('cambia de canal y omite direcciones no disponibles', (
    tester,
  ) async {
    final controladores = <ControladorPrueba>[];
    await tester.pumpWidget(
      MaterialApp(
        home: VisorCanalesMovil(
          canales: const [
            (nombre: 'Uno', url: 'https://example.invalid/uno.m3u8'),
            (nombre: 'Sin enlace', url: ''),
            (nombre: 'Dos', url: 'https://example.invalid/dos.m3u8'),
          ],
          indiceInicial: 0,
          crearControlador: (uri) {
            final controlador = ControladorPrueba(uri);
            controladores.add(controlador);
            return controlador;
          },
        ),
      ),
    );
    await tester.pump();
    await tester.tap(find.byTooltip('Canal siguiente'));
    await tester.pump();
    expect(find.text('Dos'), findsWidgets);
    expect(controladores.length, 2);
    expect(controladores.first.liberado, isTrue);
    expect(controladores.last.dataSource, 'https://example.invalid/dos.m3u8');
    await tester.tap(find.byTooltip('Canal siguiente'));
    await tester.pump();
    expect(find.text('Uno'), findsWidgets);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('iPhone oculta y restaura las barras del sistema', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    final llamadas = <MethodCall>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        llamadas.add(call);
        return null;
      },
    );
    try {
      await tester.pumpWidget(
        MaterialApp(
          home: VisorCanalesMovil(
            canales: const [
              (nombre: 'Uno', url: 'https://example.invalid/uno.m3u8'),
            ],
            indiceInicial: 0,
            crearControlador: ControladorPrueba.new,
          ),
        ),
      );
      await tester.pump();
      await tester.tap(find.byTooltip('Pantalla completa'));
      await tester.pump();
      expect(
        llamadas.any(
          (c) =>
              c.method == 'SystemChrome.setEnabledSystemUIOverlays' &&
              (c.arguments as List).isEmpty,
        ),
        isTrue,
      );
      await tester.tap(find.byTooltip('Salir de pantalla completa'));
      await tester.pump();
      expect(
        llamadas.any(
          (c) =>
              c.method == 'SystemChrome.setEnabledSystemUIOverlays' &&
              (c.arguments as List).isNotEmpty,
        ),
        isTrue,
      );
      await tester.pumpWidget(const SizedBox.shrink());
    } finally {
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      );
      debugDefaultTargetPlatformOverride = null;
    }
  });
}
