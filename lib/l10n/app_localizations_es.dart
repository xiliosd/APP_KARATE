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

  @override
  String get settingsTitle => 'Ajustes';

  @override
  String get programLoadError => 'No se pudo cargar el programa.';

  @override
  String get appTagline => 'La precisión del tigre';

  @override
  String get homeCurrentGrade => 'Tu grado';

  @override
  String get homeNoGradeTitle => 'Aún no elegiste tu grado';

  @override
  String get homeNoGradeBody =>
      'Elige tu grado en Programa para practicar lo que te piden en el examen.';

  @override
  String get homeChooseGrade => 'Elegir grado';

  @override
  String get homePractice => 'Practicar';

  @override
  String get homeNothingToPractice =>
      'Este grado no tiene elementos que la cámara pueda evaluar todavía.';

  @override
  String get programTitle => 'Programa';

  @override
  String programElementCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count elementos',
      one: '1 elemento',
    );
    return '$_temp0';
  }

  @override
  String get programPracticeGrade => 'Practicar este grado';

  @override
  String get programChooseGrade => 'Usar como mi grado';

  @override
  String get programCurrentGrade => 'Es tu grado actual';

  @override
  String get programStudyOnly => 'Solo estudio';

  @override
  String get programStudyOnlyHint =>
      'Solo estudio: la cámara todavía no lo evalúa';

  @override
  String elementCameraView(String view) {
    return 'Vista de la cámara: $view';
  }

  @override
  String get elementPractice => 'Practicar';

  @override
  String get elementStudyOnlyNote =>
      'Este elemento es solo de estudio: la cámara todavía no lo evalúa.';

  @override
  String get progressTitle => 'Progreso';

  @override
  String get progressEmpty =>
      'Todavía no has practicado. Tus resultados aparecerán aquí.';

  @override
  String progressBest(int score) {
    return 'Mejor puntuación reciente: $score/100';
  }

  @override
  String progressAttempts(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count intentos',
      one: '1 intento',
    );
    return '$_temp0';
  }

  @override
  String progressTrendUp(int points) {
    return 'Mejorando: +$points';
  }

  @override
  String progressTrendDown(int points) {
    return 'Bajando: $points';
  }

  @override
  String get progressTrendSteady => 'Estable';

  @override
  String get progressTrendUnknown => 'Sin tendencia aún: faltan intentos';

  @override
  String progressRecurringError(String criterion) {
    return 'Error frecuente: $criterion';
  }

  @override
  String get settingsLanguage => 'Idioma';

  @override
  String get settingsLanguagePhone => 'Idioma del teléfono';

  @override
  String get settingsLanguageSpanish => 'Español';

  @override
  String get settingsLanguageEnglish => 'English';

  @override
  String get settingsStrictness => 'Exigencia';

  @override
  String get strictnessFlexible => 'Flexible';

  @override
  String get strictnessNormal => 'Normal';

  @override
  String get strictnessStrict => 'Estricta';

  @override
  String settingsHoldSeconds(int seconds) {
    return 'Segundos de sostén: $seconds';
  }

  @override
  String get settingsVoice => 'Voz';

  @override
  String get settingsVoiceHint => 'La app habla durante la práctica';

  @override
  String get settingsSounds => 'Sonidos (gong)';

  @override
  String get settingsSoundsHint =>
      'Gong al terminar el sostén y, sin voz, golpes de madera (hyoshigi) en la cuenta';
}
