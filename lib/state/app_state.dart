import 'dart:async';
import 'dart:convert';

import 'package:connectivity_plus/connectivity_plus.dart';

import 'dart:math';

import 'package:flutter/foundation.dart';

import '../data/catalogo.dart';
import '../data/demo_data.dart';
import '../database/abasto_repository.dart';
import '../database/http_abasto_repository.dart';
import '../models/comunidad.dart';
import '../models/cuenta.dart';
import '../models/punto_distribucion.dart';
import '../models/reporte.dart';
import '../models/usuario.dart';
import '../services/auth_service.dart';

enum ResultadoReporte { enviado, enCola }

/// Estado global de la app: sesión, tema, catálogo, filtros, favoritas,
/// conexión y cola de reportes pendientes.
class AppState extends ChangeNotifier {
  AppState({
    required AbastoRepository local,
    required this.api,
    Stream<bool>? conexion,
    int iteracionesPbkdf2 = 12000,
    this.tutorialActivo = true,
  }) : _local = local,
       almacen = local as AlmacenLocal {
    localAuth = LocalAuthService(almacen, iteraciones: iteracionesPbkdf2);
    comunidadAuth = ComunidadAuthService(api, almacen);
    _conexionSub = (conexion ?? _conexionDelSistema()).listen((online) {
      final volvio = online && !enLinea;
      enLinea = online;
      notifyListeners();
      if (volvio && usuario?.esComunidad == true) unawaited(sincronizar());
    });
  }

  final AbastoRepository _local;

  /// false en pruebas que no quieren el tutorial de bienvenida.
  final bool tutorialActivo;

  /// true justo después de entrar por primera vez con esta cuenta.
  bool tutorialPendiente = false;
  final AlmacenLocal almacen;
  final HttpAbastoRepository api;
  late final LocalAuthService localAuth;
  late final ComunidadAuthService comunidadAuth;
  StreamSubscription<bool>? _conexionSub;

  static Stream<bool> _conexionDelSistema() async* {
    bool online(List<ConnectivityResult> r) =>
        r.any((e) => e != ConnectivityResult.none);
    try {
      final c = Connectivity();
      yield online(await c.checkConnectivity());
      yield* c.onConnectivityChanged.map(online);
    } catch (_) {
      // Plataforma sin el plugin (pruebas): se asume conexión.
    }
  }

  // --------------------------------------------------------------- sesión
  Usuario? usuario;
  bool modoOscuro = false;
  bool iniciado = false;
  bool enLinea = true;

  AbastoRepository get repo => usuario?.esComunidad == true ? api : _local;
  bool get esComunidad => usuario?.esComunidad == true;

  // ---------------------------------------------------------------- roles
  bool get esAdmin => usuario?.esAdmin == true;
  bool get esInvitado => usuario?.esInvitado ?? true;
  bool get esNegocio => usuario?.esNegocio == true;
  bool get esComprador => usuario?.esComprador == true;

  /// Reportar y guardar zonas requiere cuenta.
  bool get puedeParticipar => !esInvitado;

  /// Reseñas y quejas: compradores y administración. Un negocio no opina
  /// sobre otros negocios, para que las calificaciones sean de clientes.
  bool get puedeOpinar => !esInvitado && !esNegocio;

  /// Tienda que administra la cuenta de negocio, si ya la registró.
  PuntoDistribucion? get miTienda {
    final u = usuario;
    if (u == null || !u.esNegocio) return null;
    return puntos.where((p) => p.propietarioId == u.id).firstOrNull;
  }

  bool esMiTienda(int? puntoId) => puntoId != null && miTienda?.id == puntoId;

  /// Registrar puntos: el administrador siempre; un negocio, su única
  /// tienda; en Comunidad, cualquier cuenta registra su propio punto.
  bool get puedeRegistrarPuntos =>
      esAdmin ||
      (esComunidad && !esInvitado) ||
      (esNegocio && miTienda == null);

  bool puedeGestionar(PuntoDistribucion p) => esComunidad
      ? api.puedeEditar(p)
      : esAdmin || (esNegocio && p.propietarioId == usuario?.id);

  GestorPuntos get gestor => esComunidad ? api : _local as GestorPuntos;

  Future<PuntoDistribucion> guardarPunto(PuntoDistribucion p) async {
    final permitido = p.id == null ? puedeRegistrarPuntos : puedeGestionar(p);
    if (!permitido) {
      throw StateError('No tienes permiso para modificar este punto.');
    }
    final nuevo = p.id == null;
    final guardado = await gestor.guardarPunto(p);
    if (nuevo && esNegocio && !esComunidad && guardado.id != null) {
      await almacen.asignarPropietario(guardado.id!, usuario!.id);
      guardado.propietarioId = usuario!.id;
      await notificar(
        Notificacion(
          para: 'admin',
          tipo: 'verificacion',
          titulo: 'Tienda nueva por verificar: ${guardado.nombre}',
          cuerpo:
              '${usuario!.nombre} registró su negocio en ${guardado.zona}. Revísalo en el panel.',
          fecha: DateTime.now(),
          puntoId: guardado.id,
          origenId: usuario!.id,
        ),
      );
    }
    await cargar();
    return guardado;
  }

  /// El negocio actualiza su tienda: estado general, stock por sección,
  /// horario, teléfono y precio. Avisa a los vecinos si cambió el estado.
  Future<void> actualizarMiTienda({
    String? estado,
    Map<String, String>? inventario,
    String? horario,
    String? telefono,
    double? precio,
  }) async {
    final t = miTienda;
    if (t == null) throw StateError('Todavía no registraste tu tienda.');
    if (!puedePublicar) {
      throw StateError(
        contratoSuspendido
            ? 'Tu contrato está suspendido: la administración revisa tu tienda.'
            : 'Firma el contrato de afiliación en «Mi cuenta» para publicar stock y precios.',
      );
    }
    final cambiada = t.copia()
      ..estado = estado ?? t.estado
      ..inventario = inventario ?? t.inventario
      ..horario = horario ?? t.horario
      ..telefono = telefono ?? t.telefono
      ..precio = precio ?? t.precio
      ..ultimaActualizacion = DateTime.now().toIso8601String();
    await guardarPunto(cambiada);
    await _registrarCambiosTienda(t, cambiada);
    if (estado != null && estado != t.estado) {
      await notificar(
        Notificacion(
          para: 'todos',
          tipo: 'zona',
          titulo: '${t.nombre}: ${etiquetaCorta(estado)}',
          cuerpo: 'La tienda actualizó su stock en ${t.zona}.',
          fecha: DateTime.now(),
          puntoId: t.id,
          origenId: usuario!.id,
        ),
      );
    }
  }

  /// La administración confirma (o retira) que el negocio es real.
  Future<void> verificarPunto(PuntoDistribucion p, bool verificado) async {
    if (!esAdmin) throw StateError('Solo la administración verifica tiendas.');
    await almacen.verificarPunto(p.id!, verificado);
    for (final x in puntos.where((x) => x.id == p.id)) {
      x.verificado = verificado;
    }
    notifyListeners();
    if (p.propietarioId != null) {
      await notificar(
        Notificacion(
          para: 'u:${p.propietarioId}',
          tipo: 'verificacion',
          titulo: verificado
              ? '¡${p.nombre} ya está verificada!'
              : '${p.nombre} volvió a revisión',
          cuerpo: verificado
              ? 'Los compradores verán el sello de tienda verificada.'
              : 'La administración revisará otra vez los datos de tu tienda.',
          fecha: DateTime.now(),
          puntoId: p.id,
        ),
      );
    }
  }

  /// Catálogo con estado, verificación, calificación y quejas abiertas, en
  /// CSV (separado por `;` para que Excel en español lo abra en columnas).
  String exportarCsv() {
    String c(Object? v) => '"${'$v'.replaceAll('"', '""')}"';
    final filas = <String>[
      [
        'id',
        'nombre',
        'zona',
        'insumo',
        'estado',
        'precio_bs',
        'horario',
        'telefono',
        'verificado',
        'con_dueno',
        'calificacion',
        'resenas',
        'quejas_abiertas',
        'reportes',
        'actualizado',
      ].join(';'),
      for (final p in puntos)
        [
          p.id,
          c(p.nombre),
          c(p.zona),
          c(p.tipoInsumo),
          c(p.estado),
          p.precio.toStringAsFixed(2),
          c(p.horario),
          c(p.telefono),
          p.verificado ? 'si' : 'no',
          p.propietarioId == null ? 'no' : 'si',
          promedioDe(p.id!)?.toStringAsFixed(1) ?? '',
          resenasDe(p.id!).length,
          quejasDe(p.id!).where((q) => !q.respondida).length,
          reportesDe(p.id!).length,
          c(p.ultimaActualizacion),
        ].join(';'),
    ];
    return '\uFEFF${filas.join('\r\n')}\r\n';
  }

  /// Tiendas con dueño o puntos nuevos que esperan verificación.
  List<PuntoDistribucion> get porVerificar =>
      puntos.where((p) => !p.verificado).toList();

  Future<void> eliminarPunto(PuntoDistribucion p) async {
    if (!puedeGestionar(p)) {
      throw StateError('No tienes permiso para retirar este punto.');
    }
    await gestor.eliminarPunto(p.id!);
    await cargar();
  }

  /// Reportes de todos los usuarios, para el panel del administrador.
  Future<List<Reporte>> reportesAdmin() async {
    if (!esAdmin) return [];
    return esComunidad ? api.reportesAdmin() : _local.cargarReportes();
  }

  Future<List<Usuario>> usuariosLocales() => localAuth.usuarios();

  Future<void> cambiarRol(int id, String rol) =>
      localAuth.cambiarRol(usuario!, id, rol);

  Future<void> iniciar() async {
    try {
      modoOscuro = await almacen.leerAjuste('tema') == 'oscuro';
      sonido = await almacen.leerAjuste('sonido') != 'no';
      await localAuth.asegurarCuentasDemo();
      await _sembrarDemoCuenta();
      usuario = await localAuth.sesionActual();
      if (usuario == null && await almacen.leerAjuste('invitado') == '1') {
        usuario = Usuario.invitado.copyWith(
          zona: await almacen.leerAjuste('zona_invitado') ?? 'Centro',
        );
      }
    } catch (_) {
      // Si la base no abre, la app sigue: el login mostrará el error real.
    }
    iniciado = true;
    notifyListeners();
  }

  Future<void> entrar(Usuario u) async {
    usuario = u;
    if (u.esInvitado) await almacen.guardarAjuste('invitado', '1');
    notifyListeners();
    await cargar();
    if (!u.esInvitado) {
      await registrarEvento(TipoEvento.ingreso, dispositivoActual);
    }
    await cargarCuenta();
    final visto = await almacen.leerAjuste('tutorial_$_claveCuenta') == '1';
    tutorialPendiente = tutorialActivo && !visto;
    final n = noLeidas;
    if (n > 0) {
      _avisos.add(
        Notificacion(
          para: 'u:${u.id}',
          tipo: 'resumen',
          titulo: n == 1 ? 'Tienes 1 aviso nuevo' : 'Tienes $n avisos nuevos',
          cuerpo: misNotificaciones.first.titulo,
          fecha: DateTime.now(),
        ),
      );
    }
    if (!visto && !u.esInvitado) {
      await notificar(
        Notificacion(
          para: 'u:${u.id}',
          tipo: 'bienvenida',
          titulo: '¡Bienvenida a AbastoZona, ${u.primerNombre}!',
          cuerpo: u.esAdmin
              ? 'Tienes el rol de administrador: tu panel tiene estadísticas, verificación de tiendas y moderación.'
              : u.esNegocio
              ? 'Desde «Mi tienda» actualizas tu stock y respondes a tus clientes.'
              : 'Guarda tus zonas y te avisaremos aquí cuando algo cambie.',
          fecha: DateTime.now(),
        ),
      );
    }
    notifyListeners();
  }

  String get _claveCuenta =>
      '${usuario?.esComunidad == true
          ? 'c'
          : usuario?.esInvitado == true
          ? 'i'
          : ''}${usuario?.id ?? 0}';

  Future<void> marcarTutorialVisto() async {
    tutorialPendiente = false;
    notifyListeners();
    await almacen.guardarAjuste('tutorial_$_claveCuenta', '1');
  }

  Future<void> cerrarSesion() async {
    if (esComunidad) {
      await comunidadAuth.cerrarSesion();
    } else {
      await localAuth.cerrarSesion();
    }
    await almacen.guardarAjuste('invitado', null);
    usuario = null;
    perfil = const PerfilPersonal();
    contratos = [];
    actividad = [];
    notificaciones = [];
    puntos = [];
    reportes = [];
    favoritas = {};
    notifyListeners();
  }

  Future<void> cambiarZona(String zona) async {
    final u = usuario;
    if (u == null) return;
    if (u.esComunidad) {
      await comunidadAuth.cambiarZona(u, zona);
    } else if (u.esInvitado) {
      await almacen.guardarAjuste('zona_invitado', zona);
    } else {
      await localAuth.cambiarZona(u, zona);
    }
    usuario = u.copyWith(zona: zona);
    if (!u.esInvitado) {
      await registrarEvento(
        TipoEvento.zona,
        'Cambió su zona principal a $zona',
      );
    }
    notifyListeners();
  }

  Future<void> cambiarTema(bool oscuro) async {
    modoOscuro = oscuro;
    notifyListeners();
    await almacen.guardarAjuste('tema', oscuro ? 'oscuro' : 'claro');
  }

  // ------------------------------------------------------------ mi cuenta

  /// Versión del texto del contrato. Si cambia, hay que volver a firmar.
  static const versionContrato = '2026.12';

  PerfilPersonal perfil = const PerfilPersonal();

  /// Admin: todos los contratos. Otros roles: solo los suyos.
  List<Contrato> contratos = [];

  /// Últimos movimientos de la cuenta (ingresos, reportes, cambios...).
  List<Evento> actividad = [];

  /// Clave de la cuenta en las tablas de Mi cuenta.
  String get claveCuenta =>
      '${usuario?.esComunidad == true ? 'c' : 'l'}:${usuario?.id ?? 0}';

  static String get dispositivoActual => kIsWeb
      ? 'Navegador web'
      : switch (defaultTargetPlatform) {
          TargetPlatform.android => 'Celular Android',
          TargetPlatform.iOS => 'iPhone',
          TargetPlatform.windows => 'Computadora Windows',
          TargetPlatform.macOS => 'Mac',
          _ => 'Computadora',
        };

  /// Negocios y administradores aceptan el contrato de afiliación.
  bool get requiereContrato => esNegocio || esAdmin;

  Contrato? get miContrato =>
      contratos.where((c) => c.cuenta == claveCuenta).firstOrNull;

  bool get debeFirmar => requiereContrato && miContrato == null;
  bool get contratoSuspendido => miContrato?.vigente == false;

  /// Un negocio publica stock y precios solo con el contrato vigente.
  bool get puedePublicar => !esNegocio || miContrato?.vigente == true;

  /// Puntos de vecino: un reporte, una reseña o una queja suman uno.
  int get puntosVecino => reportes.length + misAportes;
  int misAportes = 0;

  NivelVecino get nivel => NivelVecino.de(puntosVecino);

  Future<void> cargarCuenta() async {
    if (usuario == null || esInvitado) return;
    try {
      perfil = PerfilPersonal.fromJson(await almacen.leerPerfil(claveCuenta));
      final todos = await almacen.cargarContratos();
      contratos = esAdmin
          ? todos
          : todos.where((c) => c.cuenta == claveCuenta).toList();
      actividad = await almacen.cargarEventos(cuenta: claveCuenta, limite: 60);
      misAportes = actividad
          .where(
            (e) => e.tipo == TipoEvento.resena || e.tipo == TipoEvento.queja,
          )
          .length;
    } catch (_) {
      // Sin tablas de cuenta (base antigua en pruebas): la app sigue.
    }
    notifyListeners();
  }

  Future<void> registrarEvento(
    String tipo,
    String detalle, {
    int? puntoId,
    double? antes,
    double? despues,
  }) async {
    final u = usuario;
    if (u == null || u.esInvitado) return;
    final e = Evento(
      cuenta: claveCuenta,
      usuarioId: u.id,
      tipo: tipo,
      detalle: detalle,
      fecha: DateTime.now(),
      puntoId: puntoId,
      antes: antes,
      despues: despues,
    );
    final id = await almacen.registrarEvento(e);
    actividad.insert(0, Evento.fromMap({...e.toMap(), 'id': id}));
  }

  Future<void> guardarPerfil(PerfilPersonal nuevo) async {
    final tel = nuevo.telefono.replaceAll(RegExp(r'[\s-]'), '');
    if (tel.isNotEmpty && !RegExp(r'^(\+?591)?[67]\d{7}$').hasMatch(tel)) {
      throw ArgumentError(
        'Escribe un celular boliviano de 8 dígitos (empieza con 6 o 7).',
      );
    }
    if (nuevo.ci.trim().isNotEmpty &&
        !RegExp(r'^\d{5,10}(-?[0-9A-Z]{1,3})?( ?[A-Z]{2})?$')
            .hasMatch(nuevo.ci.trim().toUpperCase())) {
      throw ArgumentError(
        'El CI admite números, complemento y expedido (p. ej. 8456123 CB).',
      );
    }
    perfil = nuevo.copyWith(telefono: tel, ci: nuevo.ci.trim().toUpperCase());
    await almacen.guardarPerfil(claveCuenta, perfil.toJson());
    await registrarEvento(TipoEvento.perfil, 'Actualizó sus datos personales');
    notifyListeners();
  }

  Future<void> cambiarPassword(String actual, String nueva) async {
    final u = usuario!;
    if (u.esComunidad) {
      await comunidadAuth.cambiarPassword(actual, nueva);
    } else {
      await localAuth.cambiarPassword(u, actual, nueva);
    }
    perfil = perfil.copyWith(passwordCambiada: DateTime.now());
    await almacen.guardarPerfil(claveCuenta, perfil.toJson());
    await registrarEvento(TipoEvento.password, 'Cambió su contraseña');
    notifyListeners();
  }

  /// Cierra la sesión en todos los dispositivos. En una cuenta local la
  /// sesión solo existe en este dispositivo.
  Future<void> cerrarEnTodos() async {
    if (esComunidad) await comunidadAuth.cerrarTodas();
    await cerrarSesion();
  }

  /// Borra la cuenta local. Los contratos firmados quedan como respaldo.
  Future<void> eliminarCuenta(String password) async {
    final u = usuario!;
    if (u.esComunidad) {
      throw StateError('Las cuentas en línea se eliminan desde el servidor.');
    }
    if (u.esAdmin) {
      throw StateError('La cuenta de administración no se puede eliminar.');
    }
    await localAuth.eliminarCuenta(u, password);
    await cerrarSesion();
  }

  /// Todo lo que la app guarda de esta cuenta, en JSON legible.
  String exportarMisDatos() {
    final u = usuario!;
    return const JsonEncoder.withIndent('  ').convert({
      'exportado': DateTime.now().toIso8601String(),
      'cuenta': {
        'id': u.id,
        'nombre': u.nombre,
        'correo': u.email,
        'rol': Rol.etiqueta(u.rolEfectivo),
        'zona': u.zona,
        'tipo': u.esComunidad ? 'En línea' : 'Este dispositivo',
      },
      'perfil': perfil.toMap(),
      'zonasGuardadas': favoritas.toList(),
      'reportes': [
        for (final r in reportes)
          {
            'punto': r.nombre,
            'zona': r.zona,
            'estado': r.estado,
            'fecha': r.fecha.toIso8601String(),
          },
      ],
      'contratos': [
        for (final c in contratos.where((c) => c.cuenta == claveCuenta))
          c.toMap()..remove('firma'),
      ],
      'actividad': [
        for (final e in actividad)
          {
            'tipo': e.tipo,
            'detalle': e.detalle,
            'fecha': e.fecha.toIso8601String(),
          },
      ],
    });
  }

  /// Firma el contrato con los datos del perfil y la firma dibujada.
  Future<Contrato> firmarContrato(List<List<(double, double)>> firma) async {
    final u = usuario!;
    if (!requiereContrato) {
      throw StateError('Solo negocios y administradores firman el contrato.');
    }
    if (!perfil.completoParaContrato) {
      throw StateError(
        'Completa tu nombre, CI, teléfono y dirección antes de firmar.',
      );
    }
    if (firma.where((t) => t.length > 1).isEmpty) {
      throw ArgumentError('Dibuja tu firma en el recuadro.');
    }
    final fecha = DateTime.now();
    final c = Contrato(
      cuenta: claveCuenta,
      usuarioId: u.id,
      nombre: perfil.nombreCompleto.trim(),
      ci: perfil.ci,
      telefono: perfil.telefono,
      direccion: perfil.direccion,
      rol: u.rolEfectivo,
      version: versionContrato,
      tienda: miTienda?.nombre ?? '',
      fecha: fecha,
      firma: firma,
      huella: Contrato.calcularHuella(
        cuenta: claveCuenta,
        nombre: perfil.nombreCompleto.trim(),
        ci: perfil.ci,
        telefono: perfil.telefono,
        rol: u.rolEfectivo,
        version: versionContrato,
        fecha: fecha,
        firma: Contrato.firmaATexto(firma),
      ),
    );
    final id = await almacen.guardarContrato(c);
    final guardado = Contrato.fromMap({...c.toMap(), 'id': id});
    contratos.insert(0, guardado);
    await registrarEvento(
      TipoEvento.contrato,
      'Firmó el contrato ${guardado.numero}',
    );
    if (u.esNegocio) {
      await notificar(
        Notificacion(
          para: 'admin',
          tipo: 'verificacion',
          titulo:
              'Contrato firmado: ${guardado.tienda.isEmpty ? guardado.nombre : guardado.tienda}',
          cuerpo: '${guardado.nombre} aceptó el contrato ${guardado.numero}.',
          fecha: fecha,
          puntoId: miTienda?.id,
          origenId: u.id,
        ),
      );
    }
    notifyListeners();
    return guardado;
  }

  /// La administración suspende (o reactiva) un contrato. La tienda deja de
  /// poder publicar mientras esté suspendida.
  Future<void> suspenderContrato(
    Contrato c,
    bool suspender, {
    String motivo = '',
  }) async {
    if (!esAdmin) {
      throw StateError('Solo la administración suspende contratos.');
    }
    final estado = suspender
        ? EstadoContrato.suspendido
        : EstadoContrato.vigente;
    await almacen.cambiarEstadoContrato(c.id!, estado);
    final i = contratos.indexWhere((x) => x.id == c.id);
    if (i >= 0) contratos[i] = contratos[i].conEstado(estado);
    await registrarEvento(
      TipoEvento.suspension,
      '${suspender ? 'Suspendió' : 'Reactivó'} el contrato ${c.numero}${motivo.isEmpty ? '' : ': $motivo'}',
    );
    await notificar(
      Notificacion(
        para: 'u:${c.usuarioId}',
        tipo: 'verificacion',
        titulo: suspender
            ? 'Tu contrato fue suspendido'
            : 'Tu contrato está vigente otra vez',
        cuerpo: suspender
            ? 'La administración revisa tu tienda por la cláusula 5 (uso prohibido). ${motivo.isEmpty ? '' : 'Motivo: $motivo'}'
            : 'Ya puedes volver a publicar stock y precios.',
        fecha: DateTime.now(),
      ),
    );
    notifyListeners();
  }

  /// Historial de cambios de una tienda (para el negocio y el admin).
  Future<List<Evento>> historialTienda(int puntoId) =>
      almacen.cargarEventos(puntoId: puntoId, limite: 100);

  /// Alertas de posible agio o manipulación para el administrador.
  Future<List<AlertaSospecha>> alertas() async {
    final eventos = await almacen.cargarEventos(limite: 1000);
    return detectarAlertas(
      eventos.where((e) => TipoEvento.deTienda.contains(e.tipo)).toList(),
      {
        for (final p in puntos)
          if (p.id != null) p.id!: p.nombre,
      },
    );
  }

  Future<void> _registrarCambiosTienda(
    PuntoDistribucion antes,
    PuntoDistribucion despues,
  ) async {
    final id = antes.id;
    if (despues.precio != antes.precio) {
      await registrarEvento(
        TipoEvento.precio,
        'Precio de Bs ${antes.precio.toStringAsFixed(2)} a Bs ${despues.precio.toStringAsFixed(2)}',
        puntoId: id,
        antes: antes.precio,
        despues: despues.precio,
      );
    }
    if (despues.estado != antes.estado ||
        !mapEquals(despues.inventario, antes.inventario)) {
      await registrarEvento(
        TipoEvento.stock,
        despues.estado != antes.estado
            ? 'Estado: ${antes.estado} → ${despues.estado}'
            : 'Actualizó el stock por sección',
        puntoId: id,
      );
    }
    if (despues.horario != antes.horario) {
      await registrarEvento(
        TipoEvento.horario,
        'Horario: ${despues.horario}',
        puntoId: id,
      );
    }
  }

  /// Datos de demostración para la defensa: perfiles, el contrato firmado
  /// de la tienda demo y un historial con una subida de precio sospechosa.
  Future<void> _sembrarDemoCuenta() async {
    if (await almacen.leerAjuste('demo_cuenta_v7') == '1') return;
    final tienda = await almacen.buscarUsuario(
      LocalAuthService.negocioDemoEmail,
    );
    final admin = await almacen.buscarUsuario(LocalAuthService.adminDemoEmail);
    final vecino = await almacen.buscarUsuario(
      LocalAuthService.compradorDemoEmail,
    );
    if (tienda == null || admin == null) return;
    final tid = tienda['id'] as int;
    const rosa = PerfilPersonal(
      nombreCompleto: 'Rosa Mamani Quispe',
      ci: '6543210 CB',
      telefono: '71234567',
      direccion: 'Av. América 1450, Cala Cala',
      emergencia: 'Juan Mamani · 76543210',
      tienda: DatosTienda(
        razonSocial: 'Almacén La Vecina',
        nit: '6543210019',
        licencia: 'LF-CBBA-2024-08812',
      ),
    );
    await almacen.guardarPerfil('l:$tid', rosa.toJson());
    await almacen.guardarPerfil(
      'l:${admin['id']}',
      const PerfilPersonal(
        nombreCompleto: 'Administración AbastoZona',
        ci: '9876543 CB',
        telefono: '70011223',
        direccion: 'Univalle, Campus Tiquipaya',
      ).toJson(),
    );
    if (vecino != null) {
      await almacen.guardarPerfil(
        'l:${vecino['id']}',
        const PerfilPersonal(
          nombreCompleto: 'Vecino Comprador',
          telefono: '68877665',
          direccion: 'Calle Junín 230, Centro',
        ).toJson(),
      );
    }
    final hace = DateTime.now().subtract(const Duration(days: 12));
    final firma = firmaDemo();
    await almacen.guardarContrato(
      Contrato(
        cuenta: 'l:$tid',
        usuarioId: tid,
        nombre: rosa.nombreCompleto,
        ci: rosa.ci,
        telefono: rosa.telefono,
        direccion: rosa.direccion,
        rol: Rol.negocio,
        version: versionContrato,
        tienda: 'Almacén La Vecina',
        fecha: hace,
        firma: firma,
        huella: Contrato.calcularHuella(
          cuenta: 'l:$tid',
          nombre: rosa.nombreCompleto,
          ci: rosa.ci,
          telefono: rosa.telefono,
          rol: Rol.negocio,
          version: versionContrato,
          fecha: hace,
          firma: Contrato.firmaATexto(firma),
        ),
      ),
    );
    const pid = LocalAuthService.negocioDemoPuntoId;
    final ahora = DateTime.now();
    Evento ev(
      String tipo,
      String detalle,
      Duration atras, {
      double? a,
      double? d,
    }) => Evento(
      cuenta: 'l:$tid',
      usuarioId: tid,
      tipo: tipo,
      detalle: detalle,
      fecha: ahora.subtract(atras),
      puntoId: pid,
      antes: a,
      despues: d,
    );
    for (final e in [
      ev(TipoEvento.horario, 'Horario: 07:00 – 21:00', const Duration(days: 3)),
      ev(
        TipoEvento.stock,
        'Estado: Poco stock → Disponible',
        const Duration(days: 2),
      ),
      ev(
        TipoEvento.precio,
        'Precio de Bs 22.50 a Bs 23.00',
        const Duration(days: 1),
        a: 22.5,
        d: 23,
      ),
      ev(
        TipoEvento.precio,
        'Precio de Bs 23.00 a Bs 35.00',
        const Duration(hours: 5),
        a: 23,
        d: 35,
      ),
      ev(
        TipoEvento.respuesta,
        'Respondió una queja de un cliente',
        const Duration(hours: 3),
      ),
    ]) {
      await almacen.registrarEvento(e);
    }
    await almacen.guardarAjuste('demo_cuenta_v7', '1');
  }

  // ------------------------------------------------------------- catálogo
  List<PuntoDistribucion> puntos = [];
  Set<String> favoritas = {};
  List<Reporte> reportes = [];
  bool cargando = false;
  bool error = false;

  /// true cuando se muestran datos guardados porque Comunidad no respondió.
  bool desdeCache = false;
  DateTime? ultimaSync;
  int pendientes = 0;

  Future<void> cargar() async {
    cargando = true;
    error = false;
    notifyListeners();
    try {
      if (esComunidad) {
        await _cargarComunidad();
      } else {
        puntos = await _local.cargarPuntos();
        favoritas = await _local.cargarFavoritas();
        reportes = await _local.cargarReportes();
        desdeCache = false;
      }
      ultimaSync = DateTime.now();
      await almacen.guardarAjuste('ultima_sync', ultimaSync!.toIso8601String());
      await _cargarComunidadLocal();
    } catch (_) {
      error = true;
      final guardada = await almacen.leerAjuste('ultima_sync');
      ultimaSync = guardada == null ? null : DateTime.tryParse(guardada);
    } finally {
      pendientes = (await almacen.cargarCola()).length;
      cargando = false;
      notifyListeners();
    }
  }

  Future<void> _cargarComunidad() async {
    try {
      final antes = {for (final p in puntos) p.id: p.estado};
      puntos = await api.cargarPuntos();
      // Avisa de cambios en las zonas guardadas desde la última carga.
      for (final p in puntos) {
        final previo = antes[p.id];
        if (previo != null &&
            previo != p.estado &&
            favoritas.contains(p.zona)) {
          await notificar(
            Notificacion(
              para: 'u:${usuario!.id}',
              tipo: 'zona',
              titulo: '${p.nombre}: ${p.estado}',
              cuerpo: 'Cambió el estado de un punto de ${p.zona}.',
              fecha: DateTime.now(),
              puntoId: p.id,
            ),
          );
        }
      }
      favoritas = await api.cargarFavoritas();
      reportes = await api.cargarReportes();
      desdeCache = false;
      await almacen.guardarCache(puntos);
      await almacen.guardarAjuste('fav_comunidad', jsonEncode([...favoritas]));
    } on ApiException catch (e) {
      if (!e.sinConexion) rethrow;
      puntos = await almacen.leerCache();
      final fav = await almacen.leerAjuste('fav_comunidad');
      favoritas = fav == null
          ? {}
          : Set<String>.from(jsonDecode(fav) as List<dynamic>);
      desdeCache = true;
      enLinea = false;
      if (puntos.isEmpty) rethrow;
    }
  }

  // ------------------------------------- reseñas, quejas y notificaciones
  List<Resena> resenas = [];
  List<Queja> quejas = [];
  List<Notificacion> notificaciones = [];
  bool sonido = true;
  int _leidasHasta = 0;
  final _avisos = StreamController<Notificacion>.broadcast();

  /// Avisos nuevos para la persona actual: la app los muestra a la derecha
  /// con sonido.
  Stream<Notificacion> get avisos => _avisos.stream;

  String get _claveLeidas => 'leidas_$_claveCuenta';

  Future<void> _cargarComunidadLocal() async {
    resenas = await almacen.cargarResenas();
    quejas = await almacen.cargarQuejas();
    notificaciones = await almacen.cargarNotificaciones();
    _leidasHasta =
        int.tryParse(await almacen.leerAjuste(_claveLeidas) ?? '') ?? 0;
  }

  bool _esParaMi(Notificacion n) {
    final u = usuario;
    if (u == null) return false;
    return switch (n.para) {
      'todos' => n.origenId == 0 || n.origenId != u.id,
      'admin' => u.esAdmin,
      _ => !u.esInvitado && n.para == 'u:${u.id}',
    };
  }

  List<Notificacion> get misNotificaciones =>
      notificaciones.where(_esParaMi).toList();

  int get noLeidas =>
      misNotificaciones.where((n) => (n.id ?? 0) > _leidasHasta).length;

  bool esNoLeida(Notificacion n) => (n.id ?? 0) > _leidasHasta;

  Future<void> marcarLeidas() async {
    final maximo = notificaciones.fold<int>(
      _leidasHasta,
      (m, n) => (n.id ?? 0) > m ? n.id! : m,
    );
    if (maximo == _leidasHasta) return;
    _leidasHasta = maximo;
    notifyListeners();
    await almacen.guardarAjuste(_claveLeidas, '$maximo');
  }

  Future<void> cambiarSonido(bool activo) async {
    sonido = activo;
    notifyListeners();
    await almacen.guardarAjuste('sonido', activo ? 'si' : 'no');
  }

  /// Guarda un aviso y, si es para quien usa la app, lo muestra al momento.
  Future<void> notificar(Notificacion n) async {
    final id = await almacen.guardarNotificacion(n);
    final guardada = Notificacion.fromMap({...n.toMap(), 'id': id});
    notificaciones.insert(0, guardada);
    notifyListeners();
    if (_esParaMi(guardada)) _avisos.add(guardada);
  }

  /// Reseñas visibles de un punto. La administración ve también las
  /// ocultas, para poder volver a mostrarlas.
  List<Resena> resenasDe(int puntoId, {bool conOcultas = false}) => resenas
      .where((r) => r.puntoId == puntoId && (conOcultas || !r.oculta))
      .toList();

  List<Queja> quejasDe(int puntoId) =>
      quejas.where((q) => q.puntoId == puntoId).toList();

  double? promedioDe(int puntoId) {
    final lista = resenasDe(puntoId);
    if (lista.isEmpty) return null;
    return lista.fold<int>(0, (s, r) => s + r.estrellas) / lista.length;
  }

  Future<void> resenar(
    PuntoDistribucion punto,
    int estrellas,
    String comentario,
  ) async {
    if (esNegocio) {
      throw StateError('Las cuentas de negocio no califican otras tiendas.');
    }
    if (!puedeParticipar) throw StateError('Crea una cuenta para opinar.');
    final r = Resena(
      puntoId: punto.id!,
      autor: usuario!.primerNombre,
      autorId: usuario!.id,
      estrellas: estrellas,
      comentario: comentario.trim(),
      fecha: DateTime.now(),
    );
    final id = await almacen.guardarResena(r);
    resenas.insert(0, Resena.fromMap({...r.toMap(), 'id': id}));
    await registrarEvento(
      TipoEvento.resena,
      'Calificó ${punto.nombre} con $estrellas ★',
    );
    notifyListeners();
    await notificar(
      Notificacion(
        para: 'admin',
        tipo: 'resena',
        titulo: 'Nueva reseña de $estrellas ★ en ${punto.nombre}',
        cuerpo: comentario.trim().isEmpty
            ? '${r.autor} calificó el punto.'
            : '${r.autor}: «${comentario.trim()}»',
        fecha: r.fecha,
        puntoId: punto.id,
        origenId: usuario!.id,
      ),
    );
    await _avisarDueno(
      punto,
      'Nueva reseña de $estrellas ★',
      comentario.trim().isEmpty
          ? '${r.autor} calificó tu tienda.'
          : '${r.autor}: «${comentario.trim()}»',
    );
  }

  Future<void> _avisarDueno(
    PuntoDistribucion punto,
    String titulo,
    String cuerpo,
  ) async {
    final dueno = puntos
        .where((p) => p.id == punto.id)
        .firstOrNull
        ?.propietarioId;
    if (dueno == null || dueno == usuario?.id) return;
    await notificar(
      Notificacion(
        para: 'u:$dueno',
        tipo: 'cliente',
        titulo: titulo,
        cuerpo: cuerpo,
        fecha: DateTime.now(),
        puntoId: punto.id,
        origenId: usuario?.id ?? 0,
      ),
    );
  }

  /// Respuesta pública del negocio (o de la administración) a una reseña.
  Future<void> responderResena(Resena r, String respuesta) async {
    if (!esAdmin && !esMiTienda(r.puntoId)) {
      throw StateError('Solo el negocio dueño puede responder.');
    }
    if (respuesta.trim().length < 2) {
      throw ArgumentError('Escribe una respuesta.');
    }
    await almacen.responderResena(r.id!, respuesta);
    _reemplazarResena(r, {'respuesta': respuesta.trim()});
    if (r.autorId != 0) {
      final punto = puntos.where((p) => p.id == r.puntoId).firstOrNull;
      await notificar(
        Notificacion(
          para: 'u:${r.autorId}',
          tipo: 'respuesta',
          titulo: '${punto?.nombre ?? 'La tienda'} respondió tu reseña',
          cuerpo: respuesta.trim(),
          fecha: DateTime.now(),
          puntoId: r.puntoId,
        ),
      );
    }
  }

  /// Moderación: oculta una reseña ofensiva o falsa (o la vuelve a mostrar).
  Future<void> ocultarResena(Resena r, bool oculta) async {
    if (!esAdmin) throw StateError('Solo la administración modera reseñas.');
    await almacen.ocultarResena(r.id!, oculta);
    _reemplazarResena(r, {'oculta': oculta ? 1 : 0});
  }

  void _reemplazarResena(Resena r, Map<String, Object?> cambios) {
    final i = resenas.indexWhere((x) => x.id == r.id);
    if (i >= 0) {
      resenas[i] = Resena.fromMap({...resenas[i].toMap(), ...cambios});
    }
    notifyListeners();
  }

  Future<Queja> quejar(
    PuntoDistribucion punto,
    String motivo,
    String detalle,
  ) async {
    if (esNegocio) {
      throw StateError('Las cuentas de negocio no presentan quejas.');
    }
    if (!puedeParticipar) throw StateError('Crea una cuenta para quejarte.');
    if (detalle.trim().length < 10) {
      throw ArgumentError('Cuenta qué pasó en al menos 10 caracteres.');
    }
    final q = Queja(
      puntoId: punto.id!,
      nombrePunto: punto.nombre,
      autor: usuario!.primerNombre,
      autorId: usuario!.id,
      motivo: motivo,
      detalle: detalle.trim(),
      fecha: DateTime.now(),
    );
    final id = await almacen.guardarQueja(q);
    final guardada = Queja.fromMap({...q.toMap(), 'id': id});
    quejas.insert(0, guardada);
    await registrarEvento(
      TipoEvento.queja,
      'Presentó la queja N.º $id sobre ${punto.nombre}',
    );
    notifyListeners();
    await notificar(
      Notificacion(
        para: 'admin',
        tipo: 'queja',
        titulo: 'Nueva queja: $motivo',
        cuerpo: '${q.autor} sobre ${punto.nombre}: ${q.detalle}',
        fecha: q.fecha,
        puntoId: punto.id,
        origenId: usuario!.id,
      ),
    );
    await notificar(
      Notificacion(
        para: 'u:${usuario!.id}',
        tipo: 'acuse',
        titulo: 'Recibimos tu queja N.º $id',
        cuerpo: 'La revisará la administración. Te avisaremos aquí cuando respondan.',
        fecha: DateTime.now(),
        puntoId: punto.id,
      ),
    );
    await _avisarDueno(punto, 'Queja sobre tu tienda: $motivo', q.detalle);
    return guardada;
  }

  Future<void> responderQueja(Queja q, String respuesta) async {
    if (!esAdmin && !esMiTienda(q.puntoId)) {
      throw StateError('Solo la administración o el negocio pueden responder.');
    }
    if (respuesta.trim().length < 5) {
      throw ArgumentError('Escribe una respuesta.');
    }
    await almacen.responderQueja(q.id!, respuesta);
    final i = quejas.indexWhere((x) => x.id == q.id);
    if (i >= 0) {
      quejas[i] = Queja.fromMap({...q.toMap(), 'respuesta': respuesta.trim()});
    }
    notifyListeners();
    if (q.autorId != 0) {
      await notificar(
        Notificacion(
          para: 'u:${q.autorId}',
          tipo: 'respuesta',
          titulo: 'Respondieron tu queja N.º ${q.id}',
          cuerpo: respuesta.trim(),
          fecha: DateTime.now(),
          puntoId: q.puntoId,
        ),
      );
    }
  }

  /// Envía la cola de reportes de Comunidad y recarga el catálogo.
  Future<void> sincronizar() async {
    if (esComunidad) {
      for (final r in await almacen.cargarCola()) {
        try {
          await api.reportar(r.puntoId, r.estado, r.fecha);
          await almacen.quitarDeCola(r.id!);
        } on ApiException catch (e) {
          if (e.sinConexion) break;
          await almacen.quitarDeCola(r.id!); // rechazado: no reintentar
        }
      }
    }
    await cargar();
  }

  Future<void> toggleFavorita(String zona) async {
    if (!puedeParticipar) {
      throw StateError('Crea una cuenta para guardar zonas.');
    }
    final valor = !favoritas.contains(zona);
    await repo.guardarFavorita(zona, valor);
    valor ? favoritas.add(zona) : favoritas.remove(zona);
    if (esComunidad) {
      await almacen.guardarAjuste('fav_comunidad', jsonEncode([...favoritas]));
    }
    notifyListeners();
  }

  Future<ResultadoReporte> reportar(
    PuntoDistribucion punto,
    String estado,
    DetalleReporte detalle,
  ) async {
    if (!puedeParticipar) throw StateError('Crea una cuenta para reportar.');
    final fecha = DateTime.now();
    var resultado = ResultadoReporte.enviado;
    try {
      await repo.reportar(
        punto.id!,
        estado,
        fecha,
        detalle: detalle,
        autor: usuario?.primerNombre ?? '',
      );
    } on ApiException catch (e) {
      if (!e.sinConexion) rethrow;
      await almacen.encolarReporte(
        ReportePendiente(puntoId: punto.id!, estado: estado, fecha: fecha),
      );
      pendientes++;
      resultado = ResultadoReporte.enCola;
    }
    final real = esComunidad && resultado == ResultadoReporte.enviado
        ? api.ultimoPuntoReportado
        : null;
    for (final p in puntos.where((p) => p.id == punto.id)) {
      p.estado = real?.estado ?? estado;
      p.ultimaActualizacion =
          real?.ultimaActualizacion ?? fecha.toIso8601String();
    }
    punto.estado = real?.estado ?? estado;
    punto.ultimaActualizacion =
        real?.ultimaActualizacion ?? fecha.toIso8601String();
    if (favoritas.contains(punto.zona) || estado == 'Agotado') {
      await notificar(
        Notificacion(
          para: 'todos',
          tipo: 'zona',
          titulo: '${punto.nombre}: ${etiquetaCorta(estado)}',
          cuerpo:
              '${usuario?.primerNombre ?? 'Un vecino'} reportó un cambio en ${punto.zona}.',
          fecha: fecha,
          puntoId: punto.id,
          origenId: usuario?.id ?? 0,
        ),
      );
    }
    reportes.insert(
      0,
      Reporte(
        puntoId: punto.id!,
        nombre: punto.nombre,
        zona: punto.zona,
        estado: estado,
        fecha: fecha,
        comentario: detalle.comentario,
        detalles: detalle.detalles,
        autor: usuario?.primerNombre ?? '',
        foto: detalle.foto,
      ),
    );
    notifyListeners();
    return resultado;
  }

  // -------------------------------------------------------------- filtros
  String zona = zonas.first;
  String tipo = tipos.first;
  String estado = 'Todos los estados';
  String consulta = '';
  String orden = 'Recomendados';

  List<PuntoDistribucion> get filtrados => filtrarCatalogo(
    puntos,
    zona: zona,
    tipo: tipo,
    estado: estado,
    consulta: consulta,
    orden: orden,
  );

  int contarCon({String? zona, String? tipo, String? estado}) =>
      filtrarCatalogo(
        puntos,
        zona: zona ?? this.zona,
        tipo: tipo ?? this.tipo,
        estado: estado ?? this.estado,
        consulta: consulta,
      ).length;

  bool get hayFiltros =>
      zona != zonas.first ||
      tipo != tipos.first ||
      estado != 'Todos los estados' ||
      consulta.isNotEmpty;

  void filtrar({
    String? zona,
    String? tipo,
    String? estado,
    String? consulta,
    String? orden,
  }) {
    this.zona = zona ?? this.zona;
    this.tipo = tipo ?? this.tipo;
    this.estado = estado ?? this.estado;
    this.consulta = consulta ?? this.consulta;
    this.orden = orden ?? this.orden;
    notifyListeners();
  }

  void limpiarFiltros() => filtrar(
    zona: zonas.first,
    tipo: tipos.first,
    estado: 'Todos los estados',
    consulta: '',
    orden: 'Recomendados',
  );

  List<PuntoDistribucion> deZona(String z) =>
      puntos.where((p) => p.zona == z).toList();

  Map<String, int> resumen(String z) => {
    for (final e in estados) e: deZona(z).where((p) => p.estado == e).length,
  };

  List<Reporte> reportesDe(int puntoId) =>
      reportes.where((r) => r.puntoId == puntoId).toList();

  @override
  void dispose() {
    _avisos.close();
    _conexionSub?.cancel();
    super.dispose();
  }
}

String etiquetaCorta(String estado) => switch (estado) {
  'Poco stock' => 'pocos insumos',
  'Agotado' => 'agotado',
  _ => 'disponible',
};

/// Firma de ejemplo (trazos normalizados) para la tienda de demostración.
List<List<(double, double)>> firmaDemo() {
  List<(double, double)> curva(double x0, double x1, double fase, double amp) =>
      [
        for (var i = 0; i <= 40; i++)
          (
            x0 + (x1 - x0) * i / 40,
            .55 + amp * sin(i / 40 * pi * 3 + fase) * (1 - i / 60),
          ),
      ];
  return [
    curva(.08, .42, 0, .22),
    curva(.40, .78, 1.2, .16),
    [(.30, .82), (.55, .78), (.88, .74)],
  ];
}
