import 'dart:convert';

import 'package:abasto_zona/database/abasto_repository.dart';
import 'package:abasto_zona/services/auth_service.dart';
import 'package:flutter_test/flutter_test.dart';

String hex(List<int> b) =>
    b.map((x) => x.toRadixString(16).padLeft(2, '0')).join();

void main() {
  test('PBKDF2-HMAC-SHA256 coincide con el vector de referencia', () {
    expect(
      hex(pbkdf2(utf8.encode('password'), utf8.encode('salt'), 1)),
      '120fb6cffcf8b32c43e7225256c4f837a86548c92ccc35480805987cb70be17b',
    );
    expect(
      hex(pbkdf2(utf8.encode('password'), utf8.encode('salt'), 2)),
      'ae4d0c95af6b46d32d0adff928f06dd02a303f8ef3c251dfd6e2d85a95474c43',
    );
  });

  test('Registro, sesión y errores de cuentas locales', () async {
    final almacen = MemoryAbastoRepository();
    final auth = LocalAuthService(almacen, iteraciones: 50);
    final u = await auth.registrar(
      nombre: 'Keyra Felipez',
      email: ' Keyra@Correo.com ',
      password: 'segura123',
      zona: 'Cala Cala',
    );
    expect(u.email, 'keyra@correo.com');
    expect(u.primerNombre, 'Keyra');
    expect((await auth.sesionActual())?.id, u.id);
    final fila = await almacen.buscarUsuario('keyra@correo.com');
    expect(fila!['hash'], isNot(contains('segura123')));

    await auth.cerrarSesion();
    expect(await auth.sesionActual(), isNull);
    await expectLater(
      auth.iniciarSesion('keyra@correo.com', 'otra-clave'),
      throwsA(isA<AuthException>()),
    );
    expect(
      (await auth.iniciarSesion('KEYRA@correo.com', 'segura123')).zona,
      'Cala Cala',
    );
    await expectLater(
      auth.registrar(
        nombre: 'Otra',
        email: 'keyra@correo.com',
        password: 'segura123',
        zona: 'Centro',
      ),
      throwsA(isA<AuthException>().having((e) => e.campo, 'campo', 'email')),
    );
    expect(
      () => validarRegistro(nombre: 'A', email: 'x@y.co', password: '12345678'),
      throwsA(isA<AuthException>()),
    );
    expect(
      () => validarRegistro(nombre: 'Ana', email: 'malo', password: '12345678'),
      throwsA(isA<AuthException>()),
    );
    expect(fuerzaPassword(''), 0);
    expect(fuerzaPassword('Abcdefgh12!?xy'), greaterThan(.7));
  });

  test(
    'Roles: admin de demo único, ciudadanos por defecto y sin autodegradarse',
    () async {
      final repo = MemoryAbastoRepository();
      final auth = LocalAuthService(repo, iteraciones: 20);
      await auth.asegurarAdministrador();
      await auth.asegurarAdministrador();
      final admin = await auth.iniciarSesion(
        LocalAuthService.adminDemoEmail,
        LocalAuthService.adminDemoPassword,
      );
      expect(admin.esAdmin, isTrue);
      final vecino = await auth.registrar(
        nombre: 'Hugo Nava',
        email: 'hugo@correo.com',
        password: 'segura123',
        zona: 'Sacaba',
      );
      expect(vecino.esAdmin, isFalse);
      expect((await auth.usuarios()).where((u) => u.esAdmin).length, 1);
      expect(
        () => auth.cambiarRol(vecino, admin.id, 'ciudadano'),
        throwsA(isA<AuthException>()),
      );
      expect(
        () => auth.cambiarRol(admin, admin.id, 'ciudadano'),
        throwsA(isA<AuthException>()),
      );
      await auth.cambiarRol(admin, vecino.id, 'administrador');
      expect(
        (await auth.iniciarSesion('hugo@correo.com', 'segura123')).esAdmin,
        isTrue,
      );
    },
  );
}
