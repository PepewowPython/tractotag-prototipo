import 'package:material_ui/material_ui.dart';
import '../core/idioma.dart';

/// Colores, letras y medidas de docs/identidad-visual.md. Las pantallas usan estos nombres, no valores sueltos.
abstract final class Colores {
  static const tinta = Color(0xFF1B1F1D);
  static const tintaSuave = Color(0xFF3A423E);
  static const textoSecundario = Color(0xFF56605B);
  static const bordeCampo = Color(0xFF7A837D);
  static const borde = Color(0xFFD7DBD8);
  static const seleccion = Color(0xFFE3E6E3);
  static const lineaDibujo = Color(0xFFB4BBB6);
  static const fondo = Color(0xFFF4F5F2);
  static const superficie = Color(0xFFFFFFFF);
  static const marca = Color(0xFF1F4FD1);
  static const marcaClara = Color(0xFF8FB0FF);
}

/// Estado de mantenimiento (RN-06). El color siempre va con [icono] y [texto].
enum EstadoMantenimiento {
  verde('Al día', Icons.check, Color(0xFFE6F4EA), Color(0xFF1F5C30), Color(0xFF2F7D43)),
  amarillo('Próxima', Icons.schedule, Color(0xFFFFF4CC), Color(0xFF7A4F0A), Color(0xFFB7791F)),
  rojo('Vencida', Icons.warning_amber_rounded, Color(0xFFFDE2DD), Color(0xFF9A3412), Color(0xFFC2410C));

  const EstadoMantenimiento(this._texto, this.icono, this.fondo, this.sobreFondo, this.borde);

  final String _texto;
  String get texto => tr(_texto);
  final IconData icono;
  final Color fondo;
  final Color sobreFondo;
  final Color borde;
}

abstract final class Medidas {
  static const margen = 20.0;
  static const separacion = 12.0;
  static const radioCampo = 12.0;
  static const radioTarjeta = 14.0;
  static const radioZona = 16.0;
  static const altoBoton = 56.0;

  /// Nada que se toque mide menos (RNF-04).
  static const tactil = 48.0;

  /// Solo para lo que flota sobre el diagrama.
  static const sombraFlotante = [BoxShadow(color: Color(0x291B1F1D), blurRadius: 14, offset: Offset(0, 2))];
}

/// El dato que se está escribiendo, cuando la pantalla pide uno solo.
const cifraGrande = TextStyle(fontFamily: 'SpaceGrotesk', fontSize: 30, fontWeight: FontWeight.w700, color: Colores.tinta);

ThemeData temaTractotag() {
  const titulos = 'SpaceGrotesk';
  const esquema = ColorScheme.light(
    primary: Colores.tinta,
    secondary: Colores.marca,
    onSurface: Colores.tinta,
    onSurfaceVariant: Colores.textoSecundario,
    outline: Colores.bordeCampo,
    outlineVariant: Colores.borde,
    error: Color(0xFF9A3412),
  );
  final formaBoton = RoundedRectangleBorder(borderRadius: BorderRadius.circular(Medidas.radioTarjeta));
  const textoBoton = TextStyle(fontFamily: 'Inter', fontSize: 16, fontWeight: FontWeight.w600);
  OutlineInputBorder bordeCampo(Color color, double ancho) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(Medidas.radioCampo),
    borderSide: BorderSide(color: color, width: ancho),
  );

  final textos = const TextTheme(
    headlineLarge: TextStyle(fontFamily: titulos, fontSize: 34, height: 1.1, letterSpacing: -.5, fontWeight: FontWeight.w700),
    headlineMedium: TextStyle(fontFamily: titulos, fontSize: 26, height: 1.15, letterSpacing: -.3, fontWeight: FontWeight.w700),
    titleLarge: TextStyle(fontFamily: titulos, fontSize: 20, height: 1.2, fontWeight: FontWeight.w700),
    titleMedium: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
    titleSmall: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
    bodyLarge: TextStyle(fontSize: 16),
    bodyMedium: TextStyle(fontSize: 14, height: 1.4),
    bodySmall: TextStyle(fontSize: 14, height: 1.35),
    labelSmall: TextStyle(fontSize: 12),
  ).apply(bodyColor: Colores.tinta, displayColor: Colores.tinta);
  return ThemeData(
    useMaterial3: true,
    colorScheme: esquema,
    scaffoldBackgroundColor: Colores.superficie,
    fontFamily: 'Inter',
    materialTapTargetSize: MaterialTapTargetSize.padded,
    // apply() pinta todo de tinta; el texto de apoyo va después, con su color.
    textTheme: textos.copyWith(bodySmall: textos.bodySmall!.copyWith(color: Colores.textoSecundario)),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(Medidas.altoBoton), shape: formaBoton, textStyle: textoBoton),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      // Acción secundaria: gris lleno, sin borde. En pantalla solo hay un botón negro.
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(Medidas.altoBoton),
        backgroundColor: Colores.seleccion,
        side: BorderSide.none,
        shape: formaBoton,
        textStyle: textoBoton,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: Colores.marca,
        minimumSize: const Size(Medidas.tactil, Medidas.tactil),
        textStyle: textoBoton.copyWith(fontSize: 14),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colores.superficie,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
      enabledBorder: bordeCampo(Colores.bordeCampo, 1),
      focusedBorder: bordeCampo(Colores.tinta, 2),
      errorBorder: bordeCampo(esquema.error, 1),
      focusedErrorBorder: bordeCampo(esquema.error, 2),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: Colores.superficie,
      surfaceTintColor: Colors.transparent,
      titleSpacing: 4,
      titleTextStyle: textos.titleLarge,
    ),
    navigationBarTheme: NavigationBarThemeData(
      height: 68,
      backgroundColor: Colores.superficie,
      surfaceTintColor: Colors.transparent,
      indicatorColor: Colors.transparent,
      iconTheme: WidgetStateProperty.resolveWith(
        (e) => IconThemeData(size: 26, color: e.contains(WidgetState.selected) ? Colores.tinta : Colores.textoSecundario),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (e) => TextStyle(
          fontFamily: 'Inter',
          fontSize: 13,
          fontWeight: e.contains(WidgetState.selected) ? FontWeight.w700 : FontWeight.w500,
          color: e.contains(WidgetState.selected) ? Colores.tinta : Colores.textoSecundario,
        ),
      ),
    ),
    dividerTheme: const DividerThemeData(color: Colores.borde, space: 1, thickness: 1),
  );
}
