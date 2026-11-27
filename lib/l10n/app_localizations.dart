import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';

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

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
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
    Locale('ar'),
    Locale('en'),
  ];

  /// No description provided for @appName.
  ///
  /// In en, this message translates to:
  /// **'Mashawir'**
  String get appName;

  /// No description provided for @switchLanguage.
  ///
  /// In en, this message translates to:
  /// **'العربية'**
  String get switchLanguage;

  /// No description provided for @tabRequest.
  ///
  /// In en, this message translates to:
  /// **'Get help'**
  String get tabRequest;

  /// No description provided for @tabWork.
  ///
  /// In en, this message translates to:
  /// **'Work'**
  String get tabWork;

  /// No description provided for @homeHeading.
  ///
  /// In en, this message translates to:
  /// **'What do you need done?'**
  String get homeHeading;

  /// No description provided for @myRequests.
  ///
  /// In en, this message translates to:
  /// **'My requests'**
  String get myRequests;

  /// No description provided for @noRequests.
  ///
  /// In en, this message translates to:
  /// **'No requests yet. Pick a category above to create one.'**
  String get noRequests;

  /// No description provided for @newOffers.
  ///
  /// In en, this message translates to:
  /// **'New offers'**
  String get newOffers;

  /// No description provided for @noOffers.
  ///
  /// In en, this message translates to:
  /// **'No offers right now. Requests sent from the Get help tab appear here.'**
  String get noOffers;

  /// No description provided for @myJobs.
  ///
  /// In en, this message translates to:
  /// **'My jobs'**
  String get myJobs;

  /// No description provided for @noJobs.
  ///
  /// In en, this message translates to:
  /// **'Jobs you accept appear here.'**
  String get noJobs;

  /// No description provided for @categoryExchange.
  ///
  /// In en, this message translates to:
  /// **'Exchange an item'**
  String get categoryExchange;

  /// No description provided for @categoryExchangeDescription.
  ///
  /// In en, this message translates to:
  /// **'Swap clothing or another purchase at a shop'**
  String get categoryExchangeDescription;

  /// No description provided for @categoryRepair.
  ///
  /// In en, this message translates to:
  /// **'Repair drop-off'**
  String get categoryRepair;

  /// No description provided for @categoryRepairDescription.
  ///
  /// In en, this message translates to:
  /// **'Take an item to a repair shop and get a receipt'**
  String get categoryRepairDescription;

  /// No description provided for @categoryFindItem.
  ///
  /// In en, this message translates to:
  /// **'Find an item'**
  String get categoryFindItem;

  /// No description provided for @categoryFindItemDescription.
  ///
  /// In en, this message translates to:
  /// **'Check local stores for something specific'**
  String get categoryFindItemDescription;

  /// No description provided for @categoryCustom.
  ///
  /// In en, this message translates to:
  /// **'Custom task'**
  String get categoryCustom;

  /// No description provided for @categoryCustomDescription.
  ///
  /// In en, this message translates to:
  /// **'Describe any other errand'**
  String get categoryCustomDescription;

  /// No description provided for @fieldTitle.
  ///
  /// In en, this message translates to:
  /// **'Task title'**
  String get fieldTitle;

  /// No description provided for @fieldPlace.
  ///
  /// In en, this message translates to:
  /// **'Shop or place'**
  String get fieldPlace;

  /// No description provided for @fieldItem.
  ///
  /// In en, this message translates to:
  /// **'Item'**
  String get fieldItem;

  /// No description provided for @fieldReplacement.
  ///
  /// In en, this message translates to:
  /// **'Replacement you want'**
  String get fieldReplacement;

  /// No description provided for @fieldProblem.
  ///
  /// In en, this message translates to:
  /// **'What needs repairing'**
  String get fieldProblem;

  /// No description provided for @fieldInstructions.
  ///
  /// In en, this message translates to:
  /// **'Instructions'**
  String get fieldInstructions;

  /// No description provided for @fieldOutcome.
  ///
  /// In en, this message translates to:
  /// **'What counts as done'**
  String get fieldOutcome;

  /// No description provided for @fieldIfUnavailable.
  ///
  /// In en, this message translates to:
  /// **'If it is unavailable'**
  String get fieldIfUnavailable;

  /// No description provided for @fieldPickupAddress.
  ///
  /// In en, this message translates to:
  /// **'Pickup address'**
  String get fieldPickupAddress;

  /// No description provided for @fieldNotes.
  ///
  /// In en, this message translates to:
  /// **'Extra notes'**
  String get fieldNotes;

  /// No description provided for @optionalField.
  ///
  /// In en, this message translates to:
  /// **'{field} (optional)'**
  String optionalField(String field);

  /// No description provided for @requiredField.
  ///
  /// In en, this message translates to:
  /// **'This field is required'**
  String get requiredField;

  /// No description provided for @preferredTime.
  ///
  /// In en, this message translates to:
  /// **'Preferred time'**
  String get preferredTime;

  /// No description provided for @asSoonAsPossible.
  ///
  /// In en, this message translates to:
  /// **'As soon as possible'**
  String get asSoonAsPossible;

  /// No description provided for @schedule.
  ///
  /// In en, this message translates to:
  /// **'Schedule'**
  String get schedule;

  /// No description provided for @timeInPast.
  ///
  /// In en, this message translates to:
  /// **'Choose a time in the future'**
  String get timeInPast;

  /// No description provided for @reviewButton.
  ///
  /// In en, this message translates to:
  /// **'Review request'**
  String get reviewButton;

  /// No description provided for @reviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Review and pay'**
  String get reviewTitle;

  /// No description provided for @serviceFee.
  ///
  /// In en, this message translates to:
  /// **'Service fee'**
  String get serviceFee;

  /// No description provided for @price.
  ///
  /// In en, this message translates to:
  /// **'JOD {amount}'**
  String price(int amount);

  /// No description provided for @demoPayment.
  ///
  /// In en, this message translates to:
  /// **'Prototype only: no real payment is taken.'**
  String get demoPayment;

  /// No description provided for @payAndSend.
  ///
  /// In en, this message translates to:
  /// **'Pay and send request'**
  String get payAndSend;

  /// No description provided for @requestSent.
  ///
  /// In en, this message translates to:
  /// **'Request sent to a tasker'**
  String get requestSent;

  /// No description provided for @statusOffered.
  ///
  /// In en, this message translates to:
  /// **'Offer sent'**
  String get statusOffered;

  /// No description provided for @statusDeclined.
  ///
  /// In en, this message translates to:
  /// **'Declined'**
  String get statusDeclined;

  /// No description provided for @statusAccepted.
  ///
  /// In en, this message translates to:
  /// **'Accepted'**
  String get statusAccepted;

  /// No description provided for @statusInProgress.
  ///
  /// In en, this message translates to:
  /// **'In progress'**
  String get statusInProgress;

  /// No description provided for @statusAwaitingConfirmation.
  ///
  /// In en, this message translates to:
  /// **'Awaiting confirmation'**
  String get statusAwaitingConfirmation;

  /// No description provided for @statusCompleted.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get statusCompleted;

  /// No description provided for @youEarn.
  ///
  /// In en, this message translates to:
  /// **'You earn'**
  String get youEarn;

  /// No description provided for @progress.
  ///
  /// In en, this message translates to:
  /// **'Progress'**
  String get progress;

  /// No description provided for @accept.
  ///
  /// In en, this message translates to:
  /// **'Accept'**
  String get accept;

  /// No description provided for @decline.
  ///
  /// In en, this message translates to:
  /// **'Decline'**
  String get decline;

  /// No description provided for @startTask.
  ///
  /// In en, this message translates to:
  /// **'Start task'**
  String get startTask;

  /// No description provided for @resultNote.
  ///
  /// In en, this message translates to:
  /// **'Result'**
  String get resultNote;

  /// No description provided for @resultNoteHint.
  ///
  /// In en, this message translates to:
  /// **'Receipt number, exchange result, price found…'**
  String get resultNoteHint;

  /// No description provided for @markDone.
  ///
  /// In en, this message translates to:
  /// **'Mark as done'**
  String get markDone;

  /// No description provided for @updateOrResult.
  ///
  /// In en, this message translates to:
  /// **'Update or final result'**
  String get updateOrResult;

  /// No description provided for @sendUpdate.
  ///
  /// In en, this message translates to:
  /// **'Send update'**
  String get sendUpdate;

  /// No description provided for @updateSent.
  ///
  /// In en, this message translates to:
  /// **'Update sent'**
  String get updateSent;

  /// No description provided for @waitingForCustomer.
  ///
  /// In en, this message translates to:
  /// **'Waiting for the customer to confirm.'**
  String get waitingForCustomer;

  /// No description provided for @waitingForTasker.
  ///
  /// In en, this message translates to:
  /// **'Waiting for a tasker to accept.'**
  String get waitingForTasker;

  /// No description provided for @sendToAnother.
  ///
  /// In en, this message translates to:
  /// **'Send to another tasker'**
  String get sendToAnother;

  /// No description provided for @taskerAccepted.
  ///
  /// In en, this message translates to:
  /// **'A tasker accepted your request.'**
  String get taskerAccepted;

  /// No description provided for @taskerWorking.
  ///
  /// In en, this message translates to:
  /// **'Your tasker is working on it.'**
  String get taskerWorking;

  /// No description provided for @confirmCompletion.
  ///
  /// In en, this message translates to:
  /// **'Confirm completion'**
  String get confirmCompletion;

  /// No description provided for @taskCompleted.
  ///
  /// In en, this message translates to:
  /// **'This task is complete.'**
  String get taskCompleted;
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
      <String>['ar', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
