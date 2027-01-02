import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../services/actualizaciones_github.dart';

class AvisoAlIniciar extends StatefulWidget {
  final GlobalKey<NavigatorState> navegador;
  final Widget child;

  const AvisoAlIniciar({
    super.key,
    required this.navegador,
    required this.child,
  });

  @override
  State<AvisoAlIniciar> createState() => _AvisoAlIniciarState();
}

class _AvisoAlIniciarState extends State<AvisoAlIniciar> {
  @override
  void initState() {
    super.initState();
    final navegador = widget.navegador;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      mostrarAvisoActualizacion(navegador);
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

Future<void> mostrarAvisoActualizacion(
  GlobalKey<NavigatorState> navegador,
) async {
  final codigo = await buscarActualizacion();
  final contexto = navegador.currentState?.overlay?.context;
  if (codigo == null || contexto == null || !contexto.mounted) return;
  final actualizar = await showDialog<bool>(
    context: contexto,
    builder: (context) => AlertDialog(
      title: const Text('Nueva actualización disponible'),
      content: const Text(
        'Hay una nueva versión de Wichí Fácil en GitHub. '
        'Podés descargarla e instalarla cuando quieras.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Más tarde'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text('Actualizar ahora'),
        ),
      ],
    ),
  );
  if (actualizar != true) return;
  try {
    if (await launchUrl(
      Uri.parse(descargaAndroid),
      mode: LaunchMode.externalApplication,
    ))
      return;
  } catch (_) {}
  final actual = navegador.currentState?.overlay?.context;
  if (actual != null && actual.mounted) {
    ScaffoldMessenger.maybeOf(actual)?.showSnackBar(
      const SnackBar(content: Text('No se pudo abrir la descarga de GitHub.')),
    );
  }
}
