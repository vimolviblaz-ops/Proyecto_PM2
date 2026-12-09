import 'package:audioplayers/audioplayers.dart';

/// Sonido corto de notificación. Las pruebas usan [SonidoSilencioso].
abstract class Sonido {
  Future<void> notificar();
}

class SonidoSilencioso implements Sonido {
  int veces = 0;
  @override
  Future<void> notificar() async => veces++;
}

class SonidoAudio implements Sonido {
  AudioPlayer? _player;

  @override
  Future<void> notificar() async {
    try {
      final player = _player ??= AudioPlayer()
        ..setReleaseMode(ReleaseMode.stop);
      await player.stop();
      await player.play(AssetSource('sounds/notificacion.wav'), volume: .8);
    } catch (_) {
      // Sin audio (navegador sin permiso de reproducción o plataforma sin
      // plugin): el aviso visual se muestra igual.
    }
  }
}
