// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'Mashawir';

  @override
  String get switchLanguage => 'العربية';

  @override
  String get tabRequest => 'Get help';

  @override
  String get tabWork => 'Work';

  @override
  String get homeHeading => 'What do you need done?';

  @override
  String get myRequests => 'My requests';

  @override
  String get noRequests =>
      'No requests yet. Pick a category above to create one.';

  @override
  String get newOffers => 'New offers';

  @override
  String get noOffers =>
      'No offers right now. Requests sent from the Get help tab appear here.';

  @override
  String get myJobs => 'My jobs';

  @override
  String get noJobs => 'Jobs you accept appear here.';

  @override
  String get categoryExchange => 'Exchange an item';

  @override
  String get categoryExchangeDescription =>
      'Swap clothing or another purchase at a shop';

  @override
  String get categoryRepair => 'Repair drop-off';

  @override
  String get categoryRepairDescription =>
      'Take an item to a repair shop and get a receipt';

  @override
  String get categoryFindItem => 'Find an item';

  @override
  String get categoryFindItemDescription =>
      'Check local stores for something specific';

  @override
  String get categoryCustom => 'Custom task';

  @override
  String get categoryCustomDescription => 'Describe any other errand';

  @override
  String get fieldTitle => 'Task title';

  @override
  String get fieldPlace => 'Shop or place';

  @override
  String get fieldItem => 'Item';

  @override
  String get fieldReplacement => 'Replacement you want';

  @override
  String get fieldProblem => 'What needs repairing';

  @override
  String get fieldInstructions => 'Instructions';

  @override
  String get fieldOutcome => 'What counts as done';

  @override
  String get fieldIfUnavailable => 'If it is unavailable';

  @override
  String get fieldPickupAddress => 'Pickup address';

  @override
  String get fieldNotes => 'Extra notes';

  @override
  String optionalField(String field) {
    return '$field (optional)';
  }

  @override
  String get requiredField => 'This field is required';

  @override
  String get preferredTime => 'Preferred time';

  @override
  String get asSoonAsPossible => 'As soon as possible';

  @override
  String get schedule => 'Schedule';

  @override
  String get timeInPast => 'Choose a time in the future';

  @override
  String get reviewButton => 'Review request';

  @override
  String get reviewTitle => 'Review and pay';

  @override
  String get serviceFee => 'Service fee';

  @override
  String price(int amount) {
    return 'JOD $amount';
  }

  @override
  String get demoPayment => 'Prototype only: no real payment is taken.';

  @override
  String get payAndSend => 'Pay and send request';

  @override
  String get requestSent => 'Request sent to a tasker';

  @override
  String get statusOffered => 'Offer sent';

  @override
  String get statusDeclined => 'Declined';

  @override
  String get statusAccepted => 'Accepted';

  @override
  String get statusInProgress => 'In progress';

  @override
  String get statusAwaitingConfirmation => 'Awaiting confirmation';

  @override
  String get statusCompleted => 'Completed';

  @override
  String get youEarn => 'You earn';

  @override
  String get progress => 'Progress';

  @override
  String get accept => 'Accept';

  @override
  String get decline => 'Decline';

  @override
  String get startTask => 'Start task';

  @override
  String get resultNote => 'Result';

  @override
  String get resultNoteHint => 'Receipt number, exchange result, price found…';

  @override
  String get markDone => 'Mark as done';

  @override
  String get updateOrResult => 'Update or final result';

  @override
  String get sendUpdate => 'Send update';

  @override
  String get updateSent => 'Update sent';

  @override
  String get waitingForCustomer => 'Waiting for the customer to confirm.';

  @override
  String get waitingForTasker => 'Waiting for a tasker to accept.';

  @override
  String get sendToAnother => 'Send to another tasker';

  @override
  String get taskerAccepted => 'A tasker accepted your request.';

  @override
  String get taskerWorking => 'Your tasker is working on it.';

  @override
  String get confirmCompletion => 'Confirm completion';

  @override
  String get taskCompleted => 'This task is complete.';
}
