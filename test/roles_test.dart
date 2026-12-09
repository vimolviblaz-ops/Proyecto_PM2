import 'dart:io';

import 'package:abasto_zona/database/abasto_repository.dart';
import 'package:abasto_zona/database/http_abasto_repository.dart';
import 'package:abasto_zona/models/usuario.dart';
import 'package:abasto_zona/services/auth_service.dart';
import 'package:abasto_zona/state/app_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'helpers.dart';

/// Lo que puede y no puede hacer cada rol: comprador, negocio y
/// administración.
void main() {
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

  test('Se crean las tres cuentas de demostración, una por rol', () async {
    final repo = MemoryAbastoRepository();
    final s = await abrir(repo);
    final roles = {for (final u in await s.usuariosLocales()) u.email: u.rol};
    expect(roles[LocalAuthService.adminDemoEmail], Rol.administrador);
    expect(roles[LocalAuthService.negocioDemoEmail], Rol.negocio);
    expect(roles[LocalAuthService.compradorDemoEmail], Rol.ciudadano);
    expect(Rol.etiqueta(Rol.ciudadano), 'Comprador');
    // Al volver a abrir no se duplican.
    await s.localAuth.asegurarCuentasDemo();
    expect((await s.usuariosLocales()).length, 3);
  });

  test(
    'El negocio administra solo su tienda y responde a sus clientes',
    () async {
      final repo = MemoryAbastoRepository();
      final s = await abrir(repo);
      await entrarComo(
        s,
        LocalAuthService.negocioDemoEmail,
        LocalAuthService.negocioDemoPassword,
      );
      expect(s.esNegocio, isTrue);
      final tienda = s.miTienda!;
      expect(tienda.nombre, 'Almacén La Vecina');
      expect(s.puedeGestionar(tienda), isTrue);
      expect(s.puedeGestionar(s.puntos.firstWhere((p) => p.id == 5)), isFalse);
      expect(s.puedeRegistrarPuntos, isFalse, reason: 'ya tiene su tienda');
      expect(s.puedeOpinar, isFalse);

      await s.actualizarMiTienda(
        estado: 'Poco stock',
        inventario: {'Higiene': 'Agotado'},
        horario: '07:00 – 21:00',
      );
      final guardada = (await repo.cargarPuntos()).firstWhere(
        (p) => p.id == tienda.id,
      );
      expect(guardada.estado, 'Poco stock');
      expect(guardada.inventario['Higiene'], 'Agotado');
      expect(guardada.horario, '07:00 – 21:00');
      expect(guardada.propietarioId, tienda.propietarioId);

      // Otra tienda no se puede tocar ni calificar.
      final otra = s.puntos.firstWhere((p) => p.id == 5);
      expect(() => s.resenar(otra, 5, 'buena'), throwsStateError);
      expect(
        () => s.guardarPunto(otra.copia()..estado = 'Agotado'),
        throwsStateError,
      );

      final resena = s.resenasDe(tienda.id!).first;
      await s.responderResena(resena, 'Gracias, la esperamos pronto.');
      expect(
        (await repo.cargarResenas())
            .firstWhere((r) => r.id == resena.id)
            .respuesta,
        'Gracias, la esperamos pronto.',
      );
      final queja = s.quejasDe(tienda.id!).first;
      await s.responderQueja(queja, 'Cambiamos la balanza, disculpe.');
      expect(s.quejasDe(tienda.id!).first.respondida, isTrue);
      final ajena = s.quejas.firstWhere((q) => q.puntoId != tienda.id);
      expect(() => s.responderQueja(ajena, 'no es mía'), throwsStateError);
    },
  );

  test('El comprador opina y la tienda recibe el aviso', () async {
    final repo = MemoryAbastoRepository();
    final s = await abrir(repo);
    await entrarComo(
      s,
      LocalAuthService.compradorDemoEmail,
      LocalAuthService.compradorDemoPassword,
    );
    expect(s.esComprador, isTrue);
    expect(s.puedeOpinar, isTrue);
    expect(s.puedeRegistrarPuntos, isFalse);
    final vecina = s.puntos.firstWhere((p) => p.id == 4);
    expect(s.puedeGestionar(vecina), isFalse);
    await s.resenar(vecina, 4, 'Buen trato.');
    expect(
      () => s.verificarPunto(vecina, true),
      throwsStateError,
      reason: 'solo la administración verifica',
    );
    final dueno = vecina.propietarioId;
    expect(
      (await repo.cargarNotificaciones()).any(
        (n) => n.para == 'u:$dueno' && n.tipo == 'cliente',
      ),
      isTrue,
    );
  });

  test(
    'La administración verifica tiendas, modera reseñas y exporta',
    () async {
      final repo = MemoryAbastoRepository();
      final s = await abrir(repo);
      await entrarComo(
        s,
        LocalAuthService.adminDemoEmail,
        LocalAuthService.adminDemoPassword,
      );
      final pendientes = s.porVerificar.length;
      expect(pendientes, greaterThan(0));
      await s.verificarPunto(s.porVerificar.first, true);
      expect(s.porVerificar.length, pendientes - 1);

      final r = s.resenasDe(1).first;
      final antes = s.resenasDe(1).length;
      await s.ocultarResena(r, true);
      expect(s.resenasDe(1).length, antes - 1);
      expect(s.resenasDe(1, conOcultas: true).length, antes);

      final csv = s.exportarCsv();
      final filas = csv.trim().split('\r\n');
      expect(csv, startsWith('\uFEFFid;nombre;zona'));
      expect(filas.length, s.puntos.length + 1);
    },
  );

  test('Un negocio nuevo registra su tienda y queda por verificar', () async {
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
    expect(s.miTienda, isNull);
    expect(s.puedeRegistrarPuntos, isTrue);
    final base = s.puntos.first.copia()
      ..id = null
      ..nombre = 'Abarrotes Don Pedro'
      ..zona = 'Sacaba';
    await s.guardarPunto(base);
    expect(s.miTienda?.nombre, 'Abarrotes Don Pedro');
    expect(s.miTienda?.verificado, isFalse);
    expect(s.puedeRegistrarPuntos, isFalse);
    expect(
      (await repo.cargarNotificaciones()).any(
        (n) => n.para == 'admin' && n.tipo == 'verificacion',
      ),
      isTrue,
    );
    expect(
      () => s.localAuth.registrar(
        nombre: 'Intruso',
        email: 'x@correo.com',
        password: 'Clave2026!',
        zona: 'Centro',
        rol: Rol.administrador,
      ),
      throwsA(isA<AuthException>()),
    );
  });

  test('SQLite v6 guarda dueño, verificación y respuestas', () async {
    sqfliteFfiInit();
    final dir = await Directory.systemTemp.createTemp('az_roles_');
    addTearDown(() => dir.delete(recursive: true));
    final repo = SqliteAbastoRepository(
      factory: databaseFactoryFfi,
      databasePath: '${dir.path}/abasto.db',
    );
    try {
      await repo.asignarPropietario(4, 2);
      await repo.verificarPunto(12, true);
      final r = (await repo.cargarResenas()).first;
      await repo.responderResena(r.id!, 'Gracias');
      await repo.ocultarResena(r.id!, true);
      final puntos = await repo.cargarPuntos();
      expect(puntos.firstWhere((p) => p.id == 4).propietarioId, 2);
      expect(puntos.firstWhere((p) => p.id == 12).verificado, isTrue);
      expect(puntos.firstWhere((p) => p.id == 1).verificado, isTrue);
      expect(puntos.firstWhere((p) => p.id == 16).verificado, isFalse);
      // Editar desde el formulario no borra el dueño.
      await repo.guardarPunto(
        puntos.firstWhere((p) => p.id == 4).copia()..horario = '08:00 – 20:00',
      );
      expect(
        (await repo.cargarPuntos()).firstWhere((p) => p.id == 4).propietarioId,
        2,
      );
      final guardada = (await repo.cargarResenas()).firstWhere(
        (x) => x.id == r.id,
      );
      expect(guardada.respuesta, 'Gracias');
      expect(guardada.oculta, isTrue);
    } finally {
      await repo.close();
    }
  });
}
