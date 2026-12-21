// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get appTitle => 'Karate';

  @override
  String get navHome => 'Inicio';

  @override
  String get navProgram => 'Programa';

  @override
  String get navProgress => 'Progreso';

  @override
  String get navSettings => 'Ajustes';

  @override
  String get settingsRecordingMode => 'Modo grabación';

  @override
  String get settingsRecordingModeHint =>
      'Graba puntos del cuerpo para calibrar criterios';

  @override
  String get recordingTitle => 'Modo grabación';

  @override
  String get recordingPrivacyNote =>
      'Solo se guardan puntos del cuerpo, nunca imágenes.';

  @override
  String get recordingPreviewLabel =>
      'Vista previa de la cámara con el esqueleto detectado';

  @override
  String get recordingCameraError =>
      'No se pudo abrir la cámara. Revisa el permiso de cámara.';

  @override
  String get recordingElementLabel => 'Elemento';

  @override
  String get recordingElementHint => 'p. ej. zenkutsu-dachi';

  @override
  String get recordingLabelLabel => 'Etiqueta';

  @override
  String get recordingLabelHint => 'correcta, o error: qué está mal';

  @override
  String get recordingViewLabel => 'Vista de la cámara';

  @override
  String get cameraViewSide => 'Lateral';

  @override
  String get cameraViewFront => 'De frente';

  @override
  String get recordingStart => 'Grabar';

  @override
  String get recordingStop => 'Detener y guardar';

  @override
  String get recordingCancel => 'Cancelar';

  @override
  String get recordingMissingFields =>
      'Escribe el elemento y la etiqueta antes de grabar.';

  @override
  String recordingCountdown(int seconds) {
    return 'Empieza en $seconds';
  }

  @override
  String recordingFrameCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Grabando: $count cuadros',
      one: 'Grabando: 1 cuadro',
    );
    return '$_temp0';
  }

  @override
  String recordingSaved(String path) {
    return 'Guardado en $path';
  }

  @override
  String get recordingSaveFailed => 'No se pudo guardar la grabación.';

  @override
  String get startupErrorTitle => 'No se pudo iniciar la aplicación';

  @override
  String get startupErrorMessage =>
      'Cierra la aplicación y vuelve a abrirla. Si el problema continúa, reinstálala o revisa el contenido del programa.';

  @override
  String get practiceVoiceReady => 'Te veo. Empezamos.';

  @override
  String practiceVoiceAnnounce(String name) {
    return '$name. Prepárate.';
  }

  @override
  String practiceVoiceCount(int count) {
    return '$count';
  }

  @override
  String get practiceVoiceHold => 'Mantén';

  @override
  String get practiceVoiceStop => 'Yame';

  @override
  String get practiceVoiceNotEvaluable => 'No pude evaluar esta repetición.';
}
