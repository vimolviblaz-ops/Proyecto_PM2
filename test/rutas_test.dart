import 'package:abasto_zona/database/abasto_repository.dart';
import 'package:abasto_zona/database/http_abasto_repository.dart';
import 'package:abasto_zona/models/usuario.dart';
import 'package:abasto_zona/router.dart';
import 'package:abasto_zona/services/auth_service.dart';
import 'package:abasto_zona/state/app_state.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

/// Rutas con go_router: qué pantallas exigen sesión.
void main() {
  Future<AppState> abrir() async {
    final s = AppState(
      local: MemoryAbastoRepository(),
      api: HttpAbastoRepository('http://api.test', client: ApiFalsa().client),
      conexion: const Stream.empty(),
      iteracionesPbkdf2: 20,
      tutorialActivo: false,
    );
    await s.iniciar();
    return s;
  }

  test('Sin sesión solo se ven splash, ingreso y registro', () async {
    final s = await abrir();
    expect(redirigir(s, Rutas.splash), isNull);
    expect(redirigir(s, Rutas.login), isNull);
    expect(redirigir(s, Rutas.registro), isNull);
    expect(redirigir(s, Rutas.inicio), Rutas.login);
    expect(redirigir(s, Rutas.punto(1)), Rutas.login);
  });

  test('El invitado navega, pero reportar exige una cuenta', () async {
    final s = await abrir();
    await s.entrar(Usuario.invitado);
    expect(redirigir(s, Rutas.inicio), isNull);
    expect(redirigir(s, Rutas.punto(1)), isNull);
    expect(redirigir(s, Rutas.reportar(1)), Rutas.login);
  });

  test('Con cuenta se puede reportar', () async {
    final s = await abrir();
    await s.entrar(
      await s.localAuth.iniciarSesion(
        LocalAuthService.compradorDemoEmail,
        LocalAuthService.compradorDemoPassword,
      ),
    );
    expect(redirigir(s, Rutas.reportar(1)), isNull);
  });
}
