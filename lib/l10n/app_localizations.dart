import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_es.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('es'),
  ];

  /// Nombre de la aplicación
  ///
  /// In es, this message translates to:
  /// **'Karate'**
  String get appTitle;

  /// No description provided for @navHome.
  ///
  /// In es, this message translates to:
  /// **'Inicio'**
  String get navHome;

  /// No description provided for @navProgram.
  ///
  /// In es, this message translates to:
  /// **'Programa'**
  String get navProgram;

  /// No description provided for @navProgress.
  ///
  /// In es, this message translates to:
  /// **'Progreso'**
  String get navProgress;

  /// No description provided for @navSettings.
  ///
  /// In es, this message translates to:
  /// **'Ajustes'**
  String get navSettings;

  /// Entrada de Ajustes que abre el modo grabación
  ///
  /// In es, this message translates to:
  /// **'Modo grabación'**
  String get settingsRecordingMode;

  /// No description provided for @settingsRecordingModeHint.
  ///
  /// In es, this message translates to:
  /// **'Graba puntos del cuerpo para calibrar criterios'**
  String get settingsRecordingModeHint;

  /// No description provided for @recordingTitle.
  ///
  /// In es, this message translates to:
  /// **'Modo grabación'**
  String get recordingTitle;

  /// No description provided for @recordingPrivacyNote.
  ///
  /// In es, this message translates to:
  /// **'Solo se guardan puntos del cuerpo, nunca imágenes.'**
  String get recordingPrivacyNote;

  /// No description provided for @recordingPreviewLabel.
  ///
  /// In es, this message translates to:
  /// **'Vista previa de la cámara con el esqueleto detectado'**
  String get recordingPreviewLabel;

  /// No description provided for @recordingCameraError.
  ///
  /// In es, this message translates to:
  /// **'No se pudo abrir la cámara. Revisa el permiso de cámara.'**
  String get recordingCameraError;

  /// No description provided for @recordingElementLabel.
  ///
  /// In es, this message translates to:
  /// **'Elemento'**
  String get recordingElementLabel;

  /// No description provided for @recordingElementHint.
  ///
  /// In es, this message translates to:
  /// **'p. ej. zenkutsu-dachi'**
  String get recordingElementHint;

  /// No description provided for @recordingLabelLabel.
  ///
  /// In es, this message translates to:
  /// **'Etiqueta'**
  String get recordingLabelLabel;

  /// No description provided for @recordingLabelHint.
  ///
  /// In es, this message translates to:
  /// **'correcta, o error: qué está mal'**
  String get recordingLabelHint;

  /// No description provided for @recordingViewLabel.
  ///
  /// In es, this message translates to:
  /// **'Vista de la cámara'**
  String get recordingViewLabel;

  /// No description provided for @cameraViewSide.
  ///
  /// In es, this message translates to:
  /// **'Lateral'**
  String get cameraViewSide;

  /// No description provided for @cameraViewFront.
  ///
  /// In es, this message translates to:
  /// **'De frente'**
  String get cameraViewFront;

  /// No description provided for @recordingStart.
  ///
  /// In es, this message translates to:
  /// **'Grabar'**
  String get recordingStart;

  /// No description provided for @recordingStop.
  ///
  /// In es, this message translates to:
  /// **'Detener y guardar'**
  String get recordingStop;

  /// No description provided for @recordingCancel.
  ///
  /// In es, this message translates to:
  /// **'Cancelar'**
  String get recordingCancel;

  /// No description provided for @recordingMissingFields.
  ///
  /// In es, this message translates to:
  /// **'Escribe el elemento y la etiqueta antes de grabar.'**
  String get recordingMissingFields;

  /// Cuenta regresiva antes de grabar
  ///
  /// In es, this message translates to:
  /// **'Empieza en {seconds}'**
  String recordingCountdown(int seconds);

  /// Cuadros grabados hasta ahora
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{Grabando: 1 cuadro} other{Grabando: {count} cuadros}}'**
  String recordingFrameCount(int count);

  /// Ruta del archivo guardado
  ///
  /// In es, this message translates to:
  /// **'Guardado en {path}'**
  String recordingSaved(String path);

  /// No description provided for @recordingSaveFailed.
  ///
  /// In es, this message translates to:
  /// **'No se pudo guardar la grabación.'**
  String get recordingSaveFailed;

  /// No description provided for @startupErrorTitle.
  ///
  /// In es, this message translates to:
  /// **'No se pudo iniciar la aplicación'**
  String get startupErrorTitle;

  /// No description provided for @startupErrorMessage.
  ///
  /// In es, this message translates to:
  /// **'Cierra la aplicación y vuelve a abrirla. Si el problema continúa, reinstálala o revisa el contenido del programa.'**
  String get startupErrorMessage;

  /// Voz: el cuerpo entero está en cuadro y empieza la sesión
  ///
  /// In es, this message translates to:
  /// **'Te veo. Empezamos.'**
  String get practiceVoiceReady;

  /// Voz: anuncia la técnica; name es el nombre japonés en romaji
  ///
  /// In es, this message translates to:
  /// **'{name}. Prepárate.'**
  String practiceVoiceAnnounce(String name);

  /// Voz: número de la cuenta regresiva (3, 2, 1)
  ///
  /// In es, this message translates to:
  /// **'{count}'**
  String practiceVoiceCount(int count);

  /// Voz: sostener la postura
  ///
  /// In es, this message translates to:
  /// **'Mantén'**
  String get practiceVoiceHold;

  /// Voz: orden japonesa de parar; igual en todos los idiomas
  ///
  /// In es, this message translates to:
  /// **'Yame'**
  String get practiceVoiceStop;

  /// Voz: la repetición no se pudo evaluar; el motivo se muestra en pantalla
  ///
  /// In es, this message translates to:
  /// **'No pude evaluar esta repetición.'**
  String get practiceVoiceNotEvaluable;

  /// No description provided for @practiceTitle.
  ///
  /// In es, this message translates to:
  /// **'Práctica'**
  String get practiceTitle;

  /// No description provided for @practiceStarting.
  ///
  /// In es, this message translates to:
  /// **'Abriendo la cámara…'**
  String get practiceStarting;

  /// No description provided for @practiceCameraError.
  ///
  /// In es, this message translates to:
  /// **'No se pudo abrir la cámara. Revisa el permiso de cámara.'**
  String get practiceCameraError;

  /// No description provided for @practiceFailureMessage.
  ///
  /// In es, this message translates to:
  /// **'La práctica se interrumpió. Inténtalo de nuevo.'**
  String get practiceFailureMessage;

  /// No description provided for @practicePreviewLabel.
  ///
  /// In es, this message translates to:
  /// **'Vista previa de la cámara con tu esqueleto'**
  String get practicePreviewLabel;

  /// Instrucción de colocación para elementos vistos de lado
  ///
  /// In es, this message translates to:
  /// **'Ponte de lado a la cámara, cuerpo entero'**
  String get practicePlacementSide;

  /// Instrucción de colocación para elementos vistos de frente
  ///
  /// In es, this message translates to:
  /// **'Ponte de frente a la cámara, cuerpo entero'**
  String get practicePlacementFront;

  /// No description provided for @practiceBodyInFrame.
  ///
  /// In es, this message translates to:
  /// **'Te veo: cuerpo entero en cuadro'**
  String get practiceBodyInFrame;

  /// No description provided for @practiceBodyNotInFrame.
  ///
  /// In es, this message translates to:
  /// **'Todavía no te veo bien. Aléjate o muévete hasta que se vea tu cuerpo entero.'**
  String get practiceBodyNotInFrame;

  /// No description provided for @practicePhaseAnnouncing.
  ///
  /// In es, this message translates to:
  /// **'Prepárate'**
  String get practicePhaseAnnouncing;

  /// No description provided for @practicePhaseHolding.
  ///
  /// In es, this message translates to:
  /// **'Mantén la postura'**
  String get practicePhaseHolding;

  /// No description provided for @practicePhaseEvaluating.
  ///
  /// In es, this message translates to:
  /// **'Evaluando…'**
  String get practicePhaseEvaluating;

  /// No description provided for @practiceReviewTitle.
  ///
  /// In es, this message translates to:
  /// **'Resumen'**
  String get practiceReviewTitle;

  /// No description provided for @practiceRepeat.
  ///
  /// In es, this message translates to:
  /// **'Repetir'**
  String get practiceRepeat;

  /// Texto de ayuda del botón Repetir; name es el nombre japonés
  ///
  /// In es, this message translates to:
  /// **'Repetir {name}'**
  String practiceRepeatTooltip(String name);

  /// No description provided for @practiceFinish.
  ///
  /// In es, this message translates to:
  /// **'Terminar'**
  String get practiceFinish;

  /// Puntuación de una repetición
  ///
  /// In es, this message translates to:
  /// **'{score}/100'**
  String resultScore(int score);

  /// No description provided for @resultScoreSemantics.
  ///
  /// In es, this message translates to:
  /// **'Puntuación: {score} de 100'**
  String resultScoreSemantics(int score);

  /// No description provided for @resultPhotoLabel.
  ///
  /// In es, this message translates to:
  /// **'Foto de {name} con el esqueleto detectado. Puntuación: {score} de 100'**
  String resultPhotoLabel(String name, int score);

  /// No description provided for @resultPhotoLabelNotEvaluable.
  ///
  /// In es, this message translates to:
  /// **'Foto de {name}. No evaluable.'**
  String resultPhotoLabelNotEvaluable(String name);

  /// Lectores de pantalla: antepuesto a cada corrección
  ///
  /// In es, this message translates to:
  /// **'Corrección'**
  String get resultCorrectionPrefix;

  /// Lectores de pantalla: antepuesto a cada criterio cumplido
  ///
  /// In es, this message translates to:
  /// **'Correcto'**
  String get resultCorrectPrefix;

  /// No description provided for @resultNotCheckedHeading.
  ///
  /// In es, this message translates to:
  /// **'Lo que la cámara no puede comprobar'**
  String get resultNotCheckedHeading;

  /// No description provided for @resultNotSaved.
  ///
  /// In es, this message translates to:
  /// **'Esta repetición no se guardó en tu historial.'**
  String get resultNotSaved;

  /// No description provided for @resultNotEvaluableWrongView.
  ///
  /// In es, this message translates to:
  /// **'No te vi en la posición pedida. Colócate como se indica e inténtalo de nuevo.'**
  String get resultNotEvaluableWrongView;

  /// No description provided for @resultNotEvaluableTooFewFrames.
  ///
  /// In es, this message translates to:
  /// **'Se captaron muy pocos cuadros. Sostén la postura sin moverte e inténtalo de nuevo.'**
  String get resultNotEvaluableTooFewFrames;

  /// No description provided for @resultNotEvaluableElement.
  ///
  /// In es, this message translates to:
  /// **'Esta postura todavía no se puede evaluar con la cámara.'**
  String get resultNotEvaluableElement;

  /// No description provided for @resultNotVisibleGeneric.
  ///
  /// In es, this message translates to:
  /// **'No se ve bien tu cuerpo. Muévete para que se vea entero.'**
  String get resultNotVisibleGeneric;

  /// No description provided for @resultNotVisibleFeet.
  ///
  /// In es, this message translates to:
  /// **'No se ven tus pies. Aléjate del teléfono hasta que se vea tu cuerpo entero.'**
  String get resultNotVisibleFeet;

  /// No description provided for @resultNotVisibleKnees.
  ///
  /// In es, this message translates to:
  /// **'No se ven tus rodillas. Aléjate del teléfono hasta que se vea tu cuerpo entero.'**
  String get resultNotVisibleKnees;

  /// No description provided for @resultNotVisibleHips.
  ///
  /// In es, this message translates to:
  /// **'No se ven tus caderas. Aléjate del teléfono hasta que se vea tu cuerpo entero.'**
  String get resultNotVisibleHips;

  /// No description provided for @resultNotVisibleShoulders.
  ///
  /// In es, this message translates to:
  /// **'No se ven tus hombros. Aléjate del teléfono hasta que se vea tu cuerpo entero.'**
  String get resultNotVisibleShoulders;

  /// No description provided for @resultNotVisibleArms.
  ///
  /// In es, this message translates to:
  /// **'No se ven tus brazos. Aléjate del teléfono hasta que se vea tu cuerpo entero.'**
  String get resultNotVisibleArms;

  /// No description provided for @resultNotVisibleHead.
  ///
  /// In es, this message translates to:
  /// **'No se ve tu cabeza. Aléjate del teléfono hasta que se vea tu cuerpo entero.'**
  String get resultNotVisibleHead;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'es'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'es':
      return AppLocalizationsEs();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
