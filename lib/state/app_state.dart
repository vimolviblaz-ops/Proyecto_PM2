import 'dart:async';
import 'dart:convert';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';

import '../data/catalogo.dart';
import '../data/demo_data.dart';
import '../database/abasto_repository.dart';
import '../database/http_abasto_repository.dart';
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

  /// Reportar y guardar zonas requiere cuenta (ciudadano o administrador).
  bool get puedeParticipar => !esInvitado;

  /// Registrar puntos: el administrador siempre; en Comunidad también los
  /// ciudadanos (comerciantes y distribuidores registran su propio punto).
  bool get puedeRegistrarPuntos => esAdmin || (esComunidad && !esInvitado);

  bool puedeGestionar(PuntoDistribucion p) =>
      esComunidad ? api.puedeEditar(p) : esAdmin;

  GestorPuntos get gestor => esComunidad ? api : _local as GestorPuntos;

  Future<PuntoDistribucion> guardarPunto(PuntoDistribucion p) async {
    if (!puedeRegistrarPuntos || (p.id != null && !puedeGestionar(p))) {
      throw StateError('No tienes permiso para modificar este punto.');
    }
    final guardado = await gestor.guardarPunto(p);
    await cargar();
    return guardado;
  }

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
      await localAuth.asegurarAdministrador();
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
  }

  Future<void> cerrarSesion() async {
    if (esComunidad) {
      await comunidadAuth.cerrarSesion();
    } else {
      await localAuth.cerrarSesion();
    }
    await almacen.guardarAjuste('invitado', null);
    usuario = null;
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
    notifyListeners();
  }

  Future<void> cambiarTema(bool oscuro) async {
    modoOscuro = oscuro;
    notifyListeners();
    await almacen.guardarAjuste('tema', oscuro ? 'oscuro' : 'claro');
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
      puntos = await api.cargarPuntos();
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
    _conexionSub?.cancel();
    super.dispose();
  }
}
