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

  @override
  String get practiceTitle => 'Práctica';

  @override
  String get practiceStarting => 'Abriendo la cámara…';

  @override
  String get practiceCameraError =>
      'No se pudo abrir la cámara. Revisa el permiso de cámara.';

  @override
  String get practiceFailureMessage =>
      'La práctica se interrumpió. Inténtalo de nuevo.';

  @override
  String get practicePreviewLabel =>
      'Vista previa de la cámara con tu esqueleto';

  @override
  String get practicePlacementSide =>
      'Ponte de lado a la cámara, cuerpo entero';

  @override
  String get practicePlacementFront =>
      'Ponte de frente a la cámara, cuerpo entero';

  @override
  String get practiceBodyInFrame => 'Te veo: cuerpo entero en cuadro';

  @override
  String get practiceBodyNotInFrame =>
      'Todavía no te veo bien. Aléjate o muévete hasta que se vea tu cuerpo entero.';

  @override
  String get practicePhaseAnnouncing => 'Prepárate';

  @override
  String get practicePhaseHolding => 'Mantén la postura';

  @override
  String get practicePhaseEvaluating => 'Evaluando…';

  @override
  String get practiceReviewTitle => 'Resumen';

  @override
  String get practiceRepeat => 'Repetir';

  @override
  String practiceRepeatTooltip(String name) {
    return 'Repetir $name';
  }

  @override
  String get practiceFinish => 'Terminar';

  @override
  String resultScore(int score) {
    return '$score/100';
  }

  @override
  String resultScoreSemantics(int score) {
    return 'Puntuación: $score de 100';
  }

  @override
  String resultPhotoLabel(String name, int score) {
    return 'Foto de $name con el esqueleto detectado. Puntuación: $score de 100';
  }

  @override
  String resultPhotoLabelNotEvaluable(String name) {
    return 'Foto de $name. No evaluable.';
  }

  @override
  String get resultCorrectionPrefix => 'Corrección';

  @override
  String get resultCorrectPrefix => 'Correcto';

  @override
  String get resultNotCheckedHeading => 'Lo que la cámara no puede comprobar';

  @override
  String get resultNotSaved => 'Esta repetición no se guardó en tu historial.';

  @override
  String get resultNotEvaluableWrongView =>
      'No te vi en la posición pedida. Colócate como se indica e inténtalo de nuevo.';

  @override
  String get resultNotEvaluableTooFewFrames =>
      'Se captaron muy pocos cuadros. Sostén la postura sin moverte e inténtalo de nuevo.';

  @override
  String get resultNotEvaluableElement =>
      'Esta postura todavía no se puede evaluar con la cámara.';

  @override
  String get resultNotVisibleGeneric =>
      'No se ve bien tu cuerpo. Muévete para que se vea entero.';

  @override
  String get resultNotVisibleFeet =>
      'No se ven tus pies. Aléjate del teléfono hasta que se vea tu cuerpo entero.';

  @override
  String get resultNotVisibleKnees =>
      'No se ven tus rodillas. Aléjate del teléfono hasta que se vea tu cuerpo entero.';

  @override
  String get resultNotVisibleHips =>
      'No se ven tus caderas. Aléjate del teléfono hasta que se vea tu cuerpo entero.';

  @override
  String get resultNotVisibleShoulders =>
      'No se ven tus hombros. Aléjate del teléfono hasta que se vea tu cuerpo entero.';

  @override
  String get resultNotVisibleArms =>
      'No se ven tus brazos. Aléjate del teléfono hasta que se vea tu cuerpo entero.';

  @override
  String get resultNotVisibleHead =>
      'No se ve tu cabeza. Aléjate del teléfono hasta que se vea tu cuerpo entero.';
}
