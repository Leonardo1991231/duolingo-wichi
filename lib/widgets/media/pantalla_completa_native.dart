import 'dart:async';

import 'package:flutter/services.dart';

Stream<bool> get cambiosPantallaCompleta => const Stream<bool>.empty();

Future<void> cambiarPantallaCompleta(bool activar) =>
    SystemChrome.setEnabledSystemUIMode(
      activar ? SystemUiMode.immersiveSticky : SystemUiMode.edgeToEdge,
    );
