import 'package:material_ui/material_ui.dart';

/// Duraciones y curvas de todas las animaciones de la app.
abstract final class AppMotion {
  static const fast = Duration(milliseconds: 150);
  static const normal = Duration(milliseconds: 300);
  static const slow = Duration(milliseconds: 500);
  static const stagger = Duration(milliseconds: 70);
  static const route = Duration(milliseconds: 350);
  static const routeBack = Duration(milliseconds: 250);
  static const theme = Duration(milliseconds: 400);
  static const out = Curves.easeOutCubic;
  static const back = Curves.easeOutBack;
}

/// true si el sistema pide reducir el movimiento: los efectos muestran
/// directamente su estado final.
bool reducirMovimiento(BuildContext context) =>
    MediaQuery.maybeDisableAnimationsOf(context) == true ||
    View.of(context).platformDispatcher.accessibilityFeatures.reduceMotion;

Duration motion(BuildContext context, Duration d) =>
    reducirMovimiento(context) ? Duration.zero : d;
