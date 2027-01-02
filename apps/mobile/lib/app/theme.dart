import 'package:material_ui/material_ui.dart';
import '../core/idioma.dart';

/// Lo pone la app antes de dibujar, según el ajuste de la persona (RF-48).
bool temaOscuro = false;

/// Colores, letras y medidas de docs/identidad-visual.md. Las pantallas usan estos nombres, no valores sueltos.
abstract final class Colores {
  static Color _segun(int claro, int oscuro) => Color(temaOscuro ? oscuro : claro);

  static Color get tinta => _segun(0xFF1B1F1D, 0xFFF1F3F1);

  /// Lo que se escribe encima de [tinta].
  static Color get sobreTinta => _segun(0xFFFFFFFF, 0xFF1B1F1D);
  static Color get tintaSuave => _segun(0xFF3A423E, 0xFFC9D0CC);
  static Color get textoSecundario => _segun(0xFF56605B, 0xFFAAB4AE);
  static Color get bordeCampo => _segun(0xFF7A837D, 0xFF8A948E);
  static Color get borde => _segun(0xFFD7DBD8, 0xFF363D39);
  static Color get seleccion => _segun(0xFFE3E6E3, 0xFF2D332F);
  static Color get lineaDibujo => _segun(0xFFB4BBB6, 0xFF59625D);
  static Color get fondo => _segun(0xFFF4F5F2, 0xFF1F2421);
  static Color get superficie => _segun(0xFFFFFFFF, 0xFF161917);
  static Color get marca => _segun(0xFF1F4FD1, 0xFF8FB0FF);
  static Color get error => _segun(0xFF9A3412, 0xFFFFB4A2);

  /// El labrado de una llanta al día, sobre [tinta].
  static Color get labrado => _segun(0xFF6FCF87, 0xFF2F7D43);

  // Iguales en los dos temas: el encabezado del ingreso y el logo sobre él.
  static const noche = Color(0xFF1B1F1D);
  static const nocheSuave = Color(0xFF3A423E);
  static const marcaClara = Color(0xFF8FB0FF);
}

/// Estado de mantenimiento (RN-06). El color siempre va con [icono] y [texto].
enum EstadoMantenimiento {
  verde('Al día', Icons.check, (0xFFE6F4EA, 0xFF1B3523), (0xFF1F5C30, 0xFF9BDCAE), Color(0xFF2F7D43)),
  amarillo('Próxima', Icons.schedule, (0xFFFFF4CC, 0xFF3D3010), (0xFF7A4F0A, 0xFFF5D27A), Color(0xFFB7791F)),
  rojo('Vencida', Icons.warning_amber_rounded, (0xFFFDE2DD, 0xFF46211A), (0xFF9A3412, 0xFFFFB4A2), Color(0xFFC2410C));

  const EstadoMantenimiento(this._texto, this.icono, this._fondo, this._sobreFondo, this.borde);

  final String _texto;
  String get texto => tr(_texto);
  final IconData icono;
  final (int, int) _fondo;
  final (int, int) _sobreFondo;
  Color get fondo => Colores._segun(_fondo.$1, _fondo.$2);
  Color get sobreFondo => Colores._segun(_sobreFondo.$1, _sobreFondo.$2);

  /// El mismo en los dos temas: lleva encima marcas blancas.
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
TextStyle get cifraGrande => TextStyle(fontFamily: 'SpaceGrotesk', fontSize: 30, fontWeight: FontWeight.w700, color: Colores.tinta);

ThemeData temaTractotag() {
  const titulos = 'SpaceGrotesk';
  final esquema = (temaOscuro ? const ColorScheme.dark() : const ColorScheme.light()).copyWith(
    primary: Colores.tinta,
    onPrimary: Colores.sobreTinta,
    secondary: Colores.marca,
    surface: Colores.superficie,
    onSurface: Colores.tinta,
    onSurfaceVariant: Colores.textoSecundario,
    outline: Colores.bordeCampo,
    outlineVariant: Colores.borde,
    error: Colores.error,
  );
  final formaBoton = RoundedRectangleBorder(borderRadius: BorderRadius.circular(Medidas.radioTarjeta));
  const textoBoton = TextStyle(fontFamily: 'Inter', fontSize: 16, fontWeight: FontWeight.w600);
  OutlineInputBorder bordeCampo(Color color, double ancho) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(Medidas.radioCampo),
    borderSide: BorderSide(color: color, width: ancho),
  );

  // Sin letterSpacing, Material pone la separación de Roboto, que en Inter queda suelta.
  final textos = const TextTheme(
    headlineLarge: TextStyle(fontFamily: titulos, fontSize: 34, height: 1.1, letterSpacing: -.5, fontWeight: FontWeight.w700),
    headlineMedium: TextStyle(fontFamily: titulos, fontSize: 26, height: 1.15, letterSpacing: -.3, fontWeight: FontWeight.w700),
    titleLarge: TextStyle(fontFamily: titulos, fontSize: 20, height: 1.2, letterSpacing: 0, fontWeight: FontWeight.w700),
    titleMedium: TextStyle(fontSize: 16, letterSpacing: 0, fontWeight: FontWeight.w600),
    titleSmall: TextStyle(fontSize: 16, letterSpacing: 0, fontWeight: FontWeight.w600),
    bodyLarge: TextStyle(fontSize: 16, letterSpacing: 0),
    bodyMedium: TextStyle(fontSize: 14, height: 1.4, letterSpacing: 0),
    bodySmall: TextStyle(fontSize: 14, height: 1.35, letterSpacing: 0),
    labelSmall: TextStyle(fontSize: 12, letterSpacing: 0),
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
    dividerTheme: DividerThemeData(color: Colores.borde, space: 1, thickness: 1),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: Colores.tinta,
      contentTextStyle: textos.bodyMedium!.copyWith(color: Colores.sobreTinta),
      actionTextColor: Colores.sobreTinta,
      // Pegado abajo: flotando taparía el último botón de la pantalla.
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(Medidas.radioTarjeta))),
    ),
    bottomSheetTheme: BottomSheetThemeData(backgroundColor: Colores.superficie),
  );
}
