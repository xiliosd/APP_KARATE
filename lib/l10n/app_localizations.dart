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
