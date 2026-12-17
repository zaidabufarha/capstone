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

  /// No description provided for @tabSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get tabSettings;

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
  /// **'Open tasks'**
  String get newOffers;

  /// No description provided for @noOffers.
  ///
  /// In en, this message translates to:
  /// **'No open tasks right now. New ones appear here.'**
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
  /// **'Building, floor and directions'**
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
  String price(String amount);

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
  /// **'Request sent'**
  String get requestSent;

  /// No description provided for @statusOffered.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get statusOffered;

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

  /// No description provided for @taskGone.
  ///
  /// In en, this message translates to:
  /// **'This task is no longer available.'**
  String get taskGone;

  /// No description provided for @reportProblem.
  ///
  /// In en, this message translates to:
  /// **'Report a problem'**
  String get reportProblem;

  /// No description provided for @reportReason.
  ///
  /// In en, this message translates to:
  /// **'What happened?'**
  String get reportReason;

  /// No description provided for @reportSent.
  ///
  /// In en, this message translates to:
  /// **'Report sent to the admins'**
  String get reportSent;

  /// No description provided for @alreadyReportedNote.
  ///
  /// In en, this message translates to:
  /// **'You reported this task. An admin will review it.'**
  String get alreadyReportedNote;

  /// No description provided for @send.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get send;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @logIn.
  ///
  /// In en, this message translates to:
  /// **'Log in'**
  String get logIn;

  /// No description provided for @logOut.
  ///
  /// In en, this message translates to:
  /// **'Log out'**
  String get logOut;

  /// No description provided for @createAccount.
  ///
  /// In en, this message translates to:
  /// **'Create account'**
  String get createAccount;

  /// No description provided for @fullName.
  ///
  /// In en, this message translates to:
  /// **'Full name'**
  String get fullName;

  /// No description provided for @phoneNumber.
  ///
  /// In en, this message translates to:
  /// **'Mobile number'**
  String get phoneNumber;

  /// No description provided for @invalidPhone.
  ///
  /// In en, this message translates to:
  /// **'Enter a Jordanian mobile number, such as 0791234567'**
  String get invalidPhone;

  /// No description provided for @password.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get password;

  /// No description provided for @currentPassword.
  ///
  /// In en, this message translates to:
  /// **'Current password'**
  String get currentPassword;

  /// No description provided for @newPassword.
  ///
  /// In en, this message translates to:
  /// **'New password'**
  String get newPassword;

  /// No description provided for @confirmPassword.
  ///
  /// In en, this message translates to:
  /// **'Repeat new password'**
  String get confirmPassword;

  /// No description provided for @passwordsDontMatch.
  ///
  /// In en, this message translates to:
  /// **'The passwords do not match'**
  String get passwordsDontMatch;

  /// No description provided for @shortPassword.
  ///
  /// In en, this message translates to:
  /// **'Use at least 8 characters'**
  String get shortPassword;

  /// No description provided for @showPassword.
  ///
  /// In en, this message translates to:
  /// **'Show password'**
  String get showPassword;

  /// No description provided for @sendCode.
  ///
  /// In en, this message translates to:
  /// **'Send code'**
  String get sendCode;

  /// No description provided for @verificationCode.
  ///
  /// In en, this message translates to:
  /// **'Verification code'**
  String get verificationCode;

  /// No description provided for @demoCode.
  ///
  /// In en, this message translates to:
  /// **'Prototype: the code is 123456.'**
  String get demoCode;

  /// No description provided for @changeDetails.
  ///
  /// In en, this message translates to:
  /// **'Change details'**
  String get changeDetails;

  /// No description provided for @connecting.
  ///
  /// In en, this message translates to:
  /// **'Connecting… The server can take a minute to wake up.'**
  String get connecting;

  /// No description provided for @cantConnect.
  ///
  /// In en, this message translates to:
  /// **'Cannot reach the server.'**
  String get cantConnect;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get retry;

  /// No description provided for @offline.
  ///
  /// In en, this message translates to:
  /// **'No connection. Trying again…'**
  String get offline;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @editName.
  ///
  /// In en, this message translates to:
  /// **'Edit name'**
  String get editName;

  /// No description provided for @changePassword.
  ///
  /// In en, this message translates to:
  /// **'Change password'**
  String get changePassword;

  /// No description provided for @passwordChanged.
  ///
  /// In en, this message translates to:
  /// **'Password changed'**
  String get passwordChanged;

  /// No description provided for @deleteAccount.
  ///
  /// In en, this message translates to:
  /// **'Delete account'**
  String get deleteAccount;

  /// No description provided for @deleteAccountWarning.
  ///
  /// In en, this message translates to:
  /// **'This cannot be undone. Open requests are removed. If one of your requests was ever accepted, or you ever accepted a task, your name, number and task records are kept for admins in case of a dispute. Otherwise your name and number are erased.'**
  String get deleteAccountWarning;

  /// No description provided for @becomeTasker.
  ///
  /// In en, this message translates to:
  /// **'Become a tasker'**
  String get becomeTasker;

  /// No description provided for @becomeTaskerText.
  ///
  /// In en, this message translates to:
  /// **'Earn money by completing errands. Apply, and an admin will call you before approving.'**
  String get becomeTaskerText;

  /// No description provided for @applyAgain.
  ///
  /// In en, this message translates to:
  /// **'Apply again'**
  String get applyAgain;

  /// No description provided for @applicationPending.
  ///
  /// In en, this message translates to:
  /// **'Your application is under review. An admin will call you.'**
  String get applicationPending;

  /// No description provided for @applicationRejected.
  ///
  /// In en, this message translates to:
  /// **'Your application was not approved.'**
  String get applicationRejected;

  /// No description provided for @contactPhone.
  ///
  /// In en, this message translates to:
  /// **'Number to call you on'**
  String get contactPhone;

  /// No description provided for @availableDays.
  ///
  /// In en, this message translates to:
  /// **'Days you can work'**
  String get availableDays;

  /// No description provided for @fromTime.
  ///
  /// In en, this message translates to:
  /// **'From'**
  String get fromTime;

  /// No description provided for @toTime.
  ///
  /// In en, this message translates to:
  /// **'To'**
  String get toTime;

  /// No description provided for @taskTypes.
  ///
  /// In en, this message translates to:
  /// **'Tasks you are willing to do'**
  String get taskTypes;

  /// No description provided for @selectAtLeastOne.
  ///
  /// In en, this message translates to:
  /// **'Choose at least one day and one task type'**
  String get selectAtLeastOne;

  /// No description provided for @submitApplication.
  ///
  /// In en, this message translates to:
  /// **'Send application'**
  String get submitApplication;

  /// No description provided for @applicationSent.
  ///
  /// In en, this message translates to:
  /// **'Application sent'**
  String get applicationSent;

  /// No description provided for @daySat.
  ///
  /// In en, this message translates to:
  /// **'Sat'**
  String get daySat;

  /// No description provided for @daySun.
  ///
  /// In en, this message translates to:
  /// **'Sun'**
  String get daySun;

  /// No description provided for @dayMon.
  ///
  /// In en, this message translates to:
  /// **'Mon'**
  String get dayMon;

  /// No description provided for @dayTue.
  ///
  /// In en, this message translates to:
  /// **'Tue'**
  String get dayTue;

  /// No description provided for @dayWed.
  ///
  /// In en, this message translates to:
  /// **'Wed'**
  String get dayWed;

  /// No description provided for @dayThu.
  ///
  /// In en, this message translates to:
  /// **'Thu'**
  String get dayThu;

  /// No description provided for @dayFri.
  ///
  /// In en, this message translates to:
  /// **'Fri'**
  String get dayFri;

  /// No description provided for @tabApplicants.
  ///
  /// In en, this message translates to:
  /// **'Applicants'**
  String get tabApplicants;

  /// No description provided for @tabReports.
  ///
  /// In en, this message translates to:
  /// **'Reports'**
  String get tabReports;

  /// No description provided for @noApplicants.
  ///
  /// In en, this message translates to:
  /// **'No applications waiting.'**
  String get noApplicants;

  /// No description provided for @noReports.
  ///
  /// In en, this message translates to:
  /// **'No open reports.'**
  String get noReports;

  /// No description provided for @approve.
  ///
  /// In en, this message translates to:
  /// **'Approve'**
  String get approve;

  /// No description provided for @reject.
  ///
  /// In en, this message translates to:
  /// **'Reject'**
  String get reject;

  /// No description provided for @statusCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get statusCancelled;

  /// No description provided for @tabJobs.
  ///
  /// In en, this message translates to:
  /// **'Jobs'**
  String get tabJobs;

  /// No description provided for @noActiveJobs.
  ///
  /// In en, this message translates to:
  /// **'No active jobs.'**
  String get noActiveJobs;

  /// No description provided for @finishedJobs.
  ///
  /// In en, this message translates to:
  /// **'Finished'**
  String get finishedJobs;

  /// No description provided for @people.
  ///
  /// In en, this message translates to:
  /// **'People'**
  String get people;

  /// No description provided for @customerLabel.
  ///
  /// In en, this message translates to:
  /// **'Customer'**
  String get customerLabel;

  /// No description provided for @taskerLabel.
  ///
  /// In en, this message translates to:
  /// **'Tasker'**
  String get taskerLabel;

  /// No description provided for @noTasker.
  ///
  /// In en, this message translates to:
  /// **'Not accepted by anyone'**
  String get noTasker;

  /// No description provided for @cancelledBy.
  ///
  /// In en, this message translates to:
  /// **'Cancelled by'**
  String get cancelledBy;

  /// No description provided for @completedBy.
  ///
  /// In en, this message translates to:
  /// **'Marked completed by'**
  String get completedBy;

  /// No description provided for @cancelRequest.
  ///
  /// In en, this message translates to:
  /// **'Cancel request'**
  String get cancelRequest;

  /// No description provided for @cancelTask.
  ///
  /// In en, this message translates to:
  /// **'Cancel task'**
  String get cancelTask;

  /// No description provided for @markCompleted.
  ///
  /// In en, this message translates to:
  /// **'Mark as completed'**
  String get markCompleted;

  /// No description provided for @confirmCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel this task? This cannot be undone.'**
  String get confirmCancel;

  /// No description provided for @confirmComplete.
  ///
  /// In en, this message translates to:
  /// **'Mark this task as completed without the customer\'s confirmation? This cannot be undone.'**
  String get confirmComplete;

  /// No description provided for @goBack.
  ///
  /// In en, this message translates to:
  /// **'Go back'**
  String get goBack;

  /// No description provided for @cancelledByYou.
  ///
  /// In en, this message translates to:
  /// **'You cancelled this task.'**
  String get cancelledByYou;

  /// No description provided for @cancelledByCustomer.
  ///
  /// In en, this message translates to:
  /// **'The customer cancelled this task.'**
  String get cancelledByCustomer;

  /// No description provided for @cancelledByAdmin.
  ///
  /// In en, this message translates to:
  /// **'An admin cancelled this task.'**
  String get cancelledByAdmin;

  /// No description provided for @completedByAdmin.
  ///
  /// In en, this message translates to:
  /// **'An admin marked this task as completed.'**
  String get completedByAdmin;

  /// No description provided for @markResolved.
  ///
  /// In en, this message translates to:
  /// **'Mark as resolved'**
  String get markResolved;

  /// No description provided for @resolvedReports.
  ///
  /// In en, this message translates to:
  /// **'Resolved problems'**
  String get resolvedReports;

  /// No description provided for @resolvedBy.
  ///
  /// In en, this message translates to:
  /// **'Resolved by'**
  String get resolvedBy;

  /// No description provided for @viewDetails.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get viewDetails;

  /// No description provided for @reportSection.
  ///
  /// In en, this message translates to:
  /// **'Report'**
  String get reportSection;

  /// No description provided for @reportedTask.
  ///
  /// In en, this message translates to:
  /// **'Task'**
  String get reportedTask;

  /// No description provided for @reporter.
  ///
  /// In en, this message translates to:
  /// **'Reported by'**
  String get reporter;

  /// No description provided for @reportedPerson.
  ///
  /// In en, this message translates to:
  /// **'Against'**
  String get reportedPerson;

  /// No description provided for @deletedUser.
  ///
  /// In en, this message translates to:
  /// **'Deleted account'**
  String get deletedUser;

  /// No description provided for @partnerNoInterface.
  ///
  /// In en, this message translates to:
  /// **'The partner interface is not available yet.'**
  String get partnerNoInterface;

  /// No description provided for @errorWrongOtp.
  ///
  /// In en, this message translates to:
  /// **'That code is not correct'**
  String get errorWrongOtp;

  /// No description provided for @errorPhoneTaken.
  ///
  /// In en, this message translates to:
  /// **'That number already has an account'**
  String get errorPhoneTaken;

  /// No description provided for @errorWrongLogin.
  ///
  /// In en, this message translates to:
  /// **'Wrong number or password'**
  String get errorWrongLogin;

  /// No description provided for @errorSignedOut.
  ///
  /// In en, this message translates to:
  /// **'Please log in again'**
  String get errorSignedOut;

  /// No description provided for @errorWrongPassword.
  ///
  /// In en, this message translates to:
  /// **'Wrong password'**
  String get errorWrongPassword;

  /// No description provided for @errorActiveTasks.
  ///
  /// In en, this message translates to:
  /// **'Finish your active tasks first'**
  String get errorActiveTasks;

  /// No description provided for @errorNotAllowed.
  ///
  /// In en, this message translates to:
  /// **'You are not allowed to do that'**
  String get errorNotAllowed;

  /// No description provided for @errorTaskTaken.
  ///
  /// In en, this message translates to:
  /// **'Someone else already took this task'**
  String get errorTaskTaken;

  /// No description provided for @errorChanged.
  ///
  /// In en, this message translates to:
  /// **'This changed in the meantime. Please check and try again.'**
  String get errorChanged;

  /// No description provided for @errorAlreadyReported.
  ///
  /// In en, this message translates to:
  /// **'You already reported this task'**
  String get errorAlreadyReported;

  /// No description provided for @errorNetwork.
  ///
  /// In en, this message translates to:
  /// **'No connection to the server'**
  String get errorNetwork;

  /// No description provided for @errorGeneric.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Please try again.'**
  String get errorGeneric;

  /// No description provided for @addIdPhotos.
  ///
  /// In en, this message translates to:
  /// **'Add all three ID photos'**
  String get addIdPhotos;

  /// No description provided for @asCustomer.
  ///
  /// In en, this message translates to:
  /// **'Your rating as a customer'**
  String get asCustomer;

  /// No description provided for @asTasker.
  ///
  /// In en, this message translates to:
  /// **'Your rating as a tasker'**
  String get asTasker;

  /// No description provided for @chat.
  ///
  /// In en, this message translates to:
  /// **'Chat'**
  String get chat;

  /// No description provided for @chatClosed.
  ///
  /// In en, this message translates to:
  /// **'This chat is closed.'**
  String get chatClosed;

  /// No description provided for @chooseFromList.
  ///
  /// In en, this message translates to:
  /// **'Choose a shop from the list'**
  String get chooseFromList;

  /// No description provided for @choosePhoto.
  ///
  /// In en, this message translates to:
  /// **'Choose from gallery'**
  String get choosePhoto;

  /// No description provided for @choosePickup.
  ///
  /// In en, this message translates to:
  /// **'Choose where to pick up and return'**
  String get choosePickup;

  /// No description provided for @directionsToPickup.
  ///
  /// In en, this message translates to:
  /// **'Directions to pickup'**
  String get directionsToPickup;

  /// No description provided for @directionsToShop.
  ///
  /// In en, this message translates to:
  /// **'Directions to the shop'**
  String get directionsToShop;

  /// No description provided for @errorNoArea.
  ///
  /// In en, this message translates to:
  /// **'Set a home area or turn on follow me'**
  String get errorNoArea;

  /// No description provided for @errorInvalidImage.
  ///
  /// In en, this message translates to:
  /// **'That photo could not be used. Try another one.'**
  String get errorInvalidImage;

  /// No description provided for @errorMaps.
  ///
  /// In en, this message translates to:
  /// **'Maps are not available right now'**
  String get errorMaps;

  /// No description provided for @followInBackground.
  ///
  /// In en, this message translates to:
  /// **'Also while the app is closed'**
  String get followInBackground;

  /// No description provided for @followMe.
  ///
  /// In en, this message translates to:
  /// **'Follow me'**
  String get followMe;

  /// No description provided for @followMeHint.
  ///
  /// In en, this message translates to:
  /// **'Get offers near wherever you are'**
  String get followMeHint;

  /// No description provided for @homeArea.
  ///
  /// In en, this message translates to:
  /// **'Home area'**
  String get homeArea;

  /// No description provided for @idBack.
  ///
  /// In en, this message translates to:
  /// **'ID back'**
  String get idBack;

  /// No description provided for @idFront.
  ///
  /// In en, this message translates to:
  /// **'ID front'**
  String get idFront;

  /// No description provided for @idPhotos.
  ///
  /// In en, this message translates to:
  /// **'ID photos'**
  String get idPhotos;

  /// No description provided for @idPhotosHint.
  ///
  /// In en, this message translates to:
  /// **'Both sides of your Jordanian ID, and a selfie holding it. Only admins see them.'**
  String get idPhotosHint;

  /// No description provided for @idSelfie.
  ///
  /// In en, this message translates to:
  /// **'Selfie with ID'**
  String get idSelfie;

  /// No description provided for @noMessages.
  ///
  /// In en, this message translates to:
  /// **'No messages yet'**
  String get noMessages;

  /// No description provided for @notSet.
  ///
  /// In en, this message translates to:
  /// **'Not set'**
  String get notSet;

  /// No description provided for @notesForAdmins.
  ///
  /// In en, this message translates to:
  /// **'Notes for the admins'**
  String get notesForAdmins;

  /// No description provided for @pickupLocation.
  ///
  /// In en, this message translates to:
  /// **'Pickup and return'**
  String get pickupLocation;

  /// No description provided for @pickupPin.
  ///
  /// In en, this message translates to:
  /// **'Pickup'**
  String get pickupPin;

  /// No description provided for @pinSet.
  ///
  /// In en, this message translates to:
  /// **'Pin set on the map'**
  String get pinSet;

  /// No description provided for @rateTitle.
  ///
  /// In en, this message translates to:
  /// **'How did it go?'**
  String get rateTitle;

  /// No description provided for @ratingNew.
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get ratingNew;

  /// No description provided for @remove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get remove;

  /// No description provided for @saved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get saved;

  /// No description provided for @searchAddress.
  ///
  /// In en, this message translates to:
  /// **'Search for an address'**
  String get searchAddress;

  /// No description provided for @searchShops.
  ///
  /// In en, this message translates to:
  /// **'Search partner shops'**
  String get searchShops;

  /// No description provided for @sendPhoto.
  ///
  /// In en, this message translates to:
  /// **'Send a photo'**
  String get sendPhoto;

  /// No description provided for @sharingLocation.
  ///
  /// In en, this message translates to:
  /// **'Sharing your location for your tasks'**
  String get sharingLocation;

  /// No description provided for @skip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get skip;

  /// No description provided for @starsForCustomer.
  ///
  /// In en, this message translates to:
  /// **'Tasker gave the customer'**
  String get starsForCustomer;

  /// No description provided for @starsForTasker.
  ///
  /// In en, this message translates to:
  /// **'Customer gave the tasker'**
  String get starsForTasker;

  /// No description provided for @takePhoto.
  ///
  /// In en, this message translates to:
  /// **'Take a photo'**
  String get takePhoto;

  /// No description provided for @typeMessage.
  ///
  /// In en, this message translates to:
  /// **'Message'**
  String get typeMessage;

  /// No description provided for @usePin.
  ///
  /// In en, this message translates to:
  /// **'Use this spot'**
  String get usePin;

  /// No description provided for @workArea.
  ///
  /// In en, this message translates to:
  /// **'Where you work'**
  String get workArea;

  /// No description provided for @workSettings.
  ///
  /// In en, this message translates to:
  /// **'Work settings'**
  String get workSettings;

  /// No description provided for @youRated.
  ///
  /// In en, this message translates to:
  /// **'Your rating'**
  String get youRated;

  /// No description provided for @kilometres.
  ///
  /// In en, this message translates to:
  /// **'{km} km'**
  String kilometres(String km);

  /// No description provided for @radius.
  ///
  /// In en, this message translates to:
  /// **'Within {km} km'**
  String radius(int km);

  /// No description provided for @ratingScore.
  ///
  /// In en, this message translates to:
  /// **'★ {score} ({count})'**
  String ratingScore(String score, int count);

  /// No description provided for @roundTrip.
  ///
  /// In en, this message translates to:
  /// **'Round trip: {distance}'**
  String roundTrip(String distance);

  /// No description provided for @stars.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 star} other{{count} stars}}'**
  String stars(num count);

  /// No description provided for @locationNeeded.
  ///
  /// In en, this message translates to:
  /// **'Allow location access in your phone settings to use this'**
  String get locationNeeded;

  /// No description provided for @taskerSeenAt.
  ///
  /// In en, this message translates to:
  /// **'Tasker location updated {time}'**
  String taskerSeenAt(String time);

  /// No description provided for @open.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get open;

  /// No description provided for @submitRating.
  ///
  /// In en, this message translates to:
  /// **'Submit'**
  String get submitRating;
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
