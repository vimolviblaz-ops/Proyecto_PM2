import 'dart:convert';
import 'dart:io';

import 'package:abasto_zona/database/abasto_repository.dart';
import 'package:abasto_zona/database/http_abasto_repository.dart';
import 'package:abasto_zona/models/cuenta.dart';
import 'package:abasto_zona/models/usuario.dart';
import 'package:abasto_zona/services/contrato_pdf.dart';
import 'package:abasto_zona/services/auth_service.dart';
import 'package:abasto_zona/state/app_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'helpers.dart';

/// «Mi cuenta»: datos personales, contraseña, contrato firmado, bitácora y
/// alertas para la administración.
void main() {
  sqfliteFfiInit();

  Future<AppState> abrir(AbastoRepository repo) async {
    final s = AppState(
      local: repo,
      api: HttpAbastoRepository('http://api.test', client: ApiFalsa().client),
      conexion: const Stream.empty(),
      iteracionesPbkdf2: 20,
      tutorialActivo: false,
    );
    await s.iniciar();
    return s;
  }

  Future<void> entrarComo(AppState s, String email, String clave) async =>
      s.entrar(await s.localAuth.iniciarSesion(email, clave));

  final trazo = [
    [(.1, .5), (.3, .4), (.5, .6), (.8, .5)],
  ];

  test('La migración a v7 crea perfiles, contratos y bitácora', () async {
    final dir = await Directory.systemTemp.createTemp('az_v7_');
    final path = '${dir.path}/abasto.db';
    final repo = SqliteAbastoRepository(
      factory: databaseFactoryFfi,
      databasePath: path,
    );
    try {
      await repo.guardarPerfil(
        'l:1',
        const PerfilPersonal(telefono: '71234567').toJson(),
      );
      expect(
        PerfilPersonal.fromJson(await repo.leerPerfil('l:1')).telefono,
        '71234567',
      );
      final id = await repo.guardarContrato(
        Contrato(
          cuenta: 'l:1',
          usuarioId: 1,
          nombre: 'Rosa',
          ci: '123456',
          telefono: '71234567',
          direccion: 'Av. América',
          rol: Rol.negocio,
          version: '2026.12',
          fecha: DateTime(2026, 12, 9),
          firma: trazo,
          huella: 'x',
        ),
      );
      await repo.cambiarEstadoContrato(id, EstadoContrato.suspendido);
      final c = (await repo.cargarContratos()).single;
      expect(c.vigente, isFalse);
      expect(c.firma.single.length, 4);
      await repo.registrarEvento(
        Evento(
          cuenta: 'l:1',
          usuarioId: 1,
          tipo: TipoEvento.precio,
          detalle: 'sube',
          fecha: DateTime(2026),
          puntoId: 4,
          antes: 20,
          despues: 30,
        ),
      );
      expect((await repo.cargarEventos(puntoId: 4)).single.despues, 30);
      expect(await repo.cargarEventos(cuenta: 'l:2'), isEmpty);
    } finally {
      await repo.close();
      await dir.delete(recursive: true);
    }
  });

  test('Datos personales: valida el celular y el CI y los guarda', () async {
    final s = await abrir(MemoryAbastoRepository());
    await entrarComo(
      s,
      LocalAuthService.compradorDemoEmail,
      LocalAuthService.compradorDemoPassword,
    );
    expect(s.perfil.telefono, '68877665', reason: 'perfil de demostración');
    await expectLater(
      s.guardarPerfil(s.perfil.copyWith(telefono: '12345')),
      throwsArgumentError,
    );
    await s.guardarPerfil(
      s.perfil.copyWith(telefono: '7 123-4567', ci: '8456123 cb'),
    );
    expect(s.perfil.telefono, '71234567');
    expect(s.perfil.ci, '8456123 CB');
    expect(s.actividad.first.tipo, TipoEvento.perfil);
    final datos = jsonDecode(s.exportarMisDatos()) as Map;
    expect((datos['perfil'] as Map)['telefono'], '71234567');
    expect(s.nivel.nombre, isNotEmpty);
  });

  test('Cambiar la contraseña pide la actual y la nueva sirve', () async {
    final s = await abrir(MemoryAbastoRepository());
    await entrarComo(
      s,
      LocalAuthService.compradorDemoEmail,
      LocalAuthService.compradorDemoPassword,
    );
    await expectLater(
      s.cambiarPassword('incorrecta1', 'NuevaClave2026'),
      throwsA(isA<AuthException>().having((e) => e.campo, 'campo', 'actual')),
    );
    await expectLater(
      s.cambiarPassword(LocalAuthService.compradorDemoPassword, 'corta'),
      throwsA(isA<AuthException>().having((e) => e.campo, 'campo', 'nueva')),
    );
    await s.cambiarPassword(
      LocalAuthService.compradorDemoPassword,
      'NuevaClave2026',
    );
    expect(s.perfil.passwordCambiada, isNotNull);
    await s.cerrarSesion();
    await expectLater(
      s.localAuth.iniciarSesion(
        LocalAuthService.compradorDemoEmail,
        LocalAuthService.compradorDemoPassword,
      ),
      throwsA(isA<AuthException>()),
    );
    final u = await s.localAuth.iniciarSesion(
      LocalAuthService.compradorDemoEmail,
      'NuevaClave2026',
    );
    expect(u.email, LocalAuthService.compradorDemoEmail);
  });

  test('Un negocio nuevo firma el contrato antes de publicar; el admin lo suspende', () async {
    final repo = MemoryAbastoRepository();
    final s = await abrir(repo);
    final u = await s.localAuth.registrar(
      nombre: 'Don Pedro',
      email: 'pedro@correo.com',
      password: 'Tienda2026!',
      zona: 'Sacaba',
      rol: Rol.negocio,
    );
    await s.entrar(u);
    await s.guardarPunto(
      s.puntos.first.copia()
        ..id = null
        ..nombre = 'Abarrotes Don Pedro',
    );
    expect(s.debeFirmar, isTrue);
    expect(s.puedePublicar, isFalse);
    await expectLater(
      s.actualizarMiTienda(estado: 'Agotado'),
      throwsStateError,
    );
    // Sin datos completos no se puede firmar.
    await expectLater(s.firmarContrato(trazo), throwsStateError);
    await s.guardarPerfil(
      const PerfilPersonal(
        nombreCompleto: 'Pedro Rojas Vargas',
        ci: '5123456 CB',
        telefono: '70123456',
        direccion: 'Calle Bolívar 12, Sacaba',
      ),
    );
    await expectLater(s.firmarContrato(const []), throwsArgumentError);
    final c = await s.firmarContrato(trazo);
    expect(c.numero, startsWith('AZ-'));
    expect(c.huella, hasLength(64));
    expect(c.tienda, 'Abarrotes Don Pedro');
    expect(s.puedePublicar, isTrue);
    await s.actualizarMiTienda(estado: 'Agotado', precio: 99);
    final historial = await s.historialTienda(s.miTienda!.id!);
    expect(
      historial.map((e) => e.tipo),
      containsAll([TipoEvento.precio, TipoEvento.stock]),
    );

    // La administración suspende el contrato.
    await s.cerrarSesion();
    await entrarComo(
      s,
      LocalAuthService.adminDemoEmail,
      LocalAuthService.adminDemoPassword,
    );
    expect(s.debeFirmar, isTrue, reason: 'el admin también firma');
    expect(s.contratos.length, 2, reason: 've el de la tienda demo y el nuevo');
    final alertas = await s.alertas();
    expect(alertas.any((a) => a.motivo == MotivoAlerta.precio), isTrue);
    await s.suspenderContrato(
      s.contratos.firstWhere((x) => x.usuarioId == u.id),
      true,
      motivo: 'Precio de reventa',
    );
    await s.cerrarSesion();
    await entrarComo(s, 'pedro@correo.com', 'Tienda2026!');
    expect(s.contratoSuspendido, isTrue);
    await expectLater(
      s.actualizarMiTienda(estado: 'Disponible'),
      throwsStateError,
    );
    expect(
      s.misNotificaciones.any((n) => n.titulo.contains('suspendido')),
      isTrue,
    );
  });

  test(
    'La tienda demo ya tiene su contrato vigente y puede publicar',
    () async {
      final s = await abrir(MemoryAbastoRepository());
      await entrarComo(
        s,
        LocalAuthService.negocioDemoEmail,
        LocalAuthService.negocioDemoPassword,
      );
      expect(s.miContrato?.vigente, isTrue);
      expect(s.perfil.tienda.nit, isNotEmpty);
      expect(s.puedePublicar, isTrue);
    },
  );

  test('Eliminar la cuenta local pide la contraseña', () async {
    final repo = MemoryAbastoRepository();
    final s = await abrir(repo);
    final u = await s.localAuth.registrar(
      nombre: 'Ana',
      email: 'ana@correo.com',
      password: 'Clave2026x',
      zona: 'Centro',
    );
    await s.entrar(u);
    await expectLater(s.eliminarCuenta('otra'), throwsA(isA<AuthException>()));
    await s.eliminarCuenta('Clave2026x');
    expect(s.usuario, isNull);
    expect(await repo.buscarUsuario('ana@correo.com'), isNull);
  });

  test('Alertas: subida fuerte de precio y muchos cambios seguidos', () {
    final t0 = DateTime(2026, 12, 9, 10);
    Evento e(String tipo, int min, {double? a, double? d}) => Evento(
      cuenta: 'l:1',
      usuarioId: 1,
      tipo: tipo,
      detalle: '',
      fecha: t0.add(Duration(minutes: min)),
      puntoId: 7,
      antes: a,
      despues: d,
    );
    final alertas = detectarAlertas(
      [
        e(TipoEvento.precio, 0, a: 22, d: 23),
        e(TipoEvento.precio, 5, a: 23, d: 40),
        for (var i = 0; i < 5; i++) e(TipoEvento.stock, 10 + i * 4),
      ],
      {7: 'Gas Sur'},
    );
    expect(alertas.map((a) => a.motivo).toSet(), {
      MotivoAlerta.precio,
      MotivoAlerta.cambios,
    });
    expect(NivelVecino.de(0).numero, 1);
    expect(NivelVecino.de(16).nombre, 'Vecino de confianza');
    expect(NivelVecino.de(7).progreso(7), closeTo(.2, .01));
  });

  test('El contrato firmado se exporta a PDF con su firma', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final s = await abrir(MemoryAbastoRepository());
    await entrarComo(
      s,
      LocalAuthService.negocioDemoEmail,
      LocalAuthService.negocioDemoPassword,
    );
    final bytes = await contratoPdf(s.miContrato!);
    expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
    expect(bytes.length, greaterThan(5000));
    File('build/contrato_demo.pdf').writeAsBytesSync(bytes);
  });
}
