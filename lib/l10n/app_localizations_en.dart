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
  String get tabSettings => 'Settings';

  @override
  String get homeHeading => 'What do you need done?';

  @override
  String get myRequests => 'My requests';

  @override
  String get noRequests =>
      'No requests yet. Pick a category above to create one.';

  @override
  String get newOffers => 'Open tasks';

  @override
  String get noOffers => 'No open tasks right now. New ones appear here.';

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
  String get fieldPickupAddress => 'Building, floor and directions';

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
  String price(String amount) {
    return 'JOD $amount';
  }

  @override
  String get demoPayment => 'Prototype only: no real payment is taken.';

  @override
  String get payAndSend => 'Pay and send request';

  @override
  String get requestSent => 'Request sent';

  @override
  String get statusOffered => 'Open';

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
  String get waitingForCustomer => 'Waiting for the customer to confirm.';

  @override
  String get waitingForTasker => 'Waiting for a tasker to accept.';

  @override
  String get taskerAccepted => 'A tasker accepted your request.';

  @override
  String get taskerWorking => 'Your tasker is working on it.';

  @override
  String get confirmCompletion => 'Confirm completion';

  @override
  String get taskCompleted => 'This task is complete.';

  @override
  String get taskGone => 'This task is no longer available.';

  @override
  String get reportProblem => 'Report a problem';

  @override
  String get reportReason => 'What happened?';

  @override
  String get reportSent => 'Report sent to the admins';

  @override
  String get alreadyReportedNote =>
      'You reported this task. An admin will review it.';

  @override
  String get send => 'Send';

  @override
  String get save => 'Save';

  @override
  String get cancel => 'Cancel';

  @override
  String get logIn => 'Log in';

  @override
  String get logOut => 'Log out';

  @override
  String get createAccount => 'Create account';

  @override
  String get fullName => 'Full name';

  @override
  String get phoneNumber => 'Mobile number';

  @override
  String get invalidPhone =>
      'Enter a Jordanian mobile number, such as 0791234567';

  @override
  String get password => 'Password';

  @override
  String get currentPassword => 'Current password';

  @override
  String get newPassword => 'New password';

  @override
  String get confirmPassword => 'Repeat new password';

  @override
  String get passwordsDontMatch => 'The passwords do not match';

  @override
  String get shortPassword => 'Use at least 8 characters';

  @override
  String get showPassword => 'Show password';

  @override
  String get sendCode => 'Send code';

  @override
  String get verificationCode => 'Verification code';

  @override
  String get demoCode => 'Prototype: the code is 123456.';

  @override
  String get changeDetails => 'Change details';

  @override
  String get connecting =>
      'Connecting… The server can take a minute to wake up.';

  @override
  String get cantConnect => 'Cannot reach the server.';

  @override
  String get retry => 'Try again';

  @override
  String get offline => 'No connection. Trying again…';

  @override
  String get language => 'Language';

  @override
  String get editName => 'Edit name';

  @override
  String get changePassword => 'Change password';

  @override
  String get passwordChanged => 'Password changed';

  @override
  String get deleteAccount => 'Delete account';

  @override
  String get deleteAccountWarning =>
      'This cannot be undone. Open requests are removed. If one of your requests was ever accepted, or you ever accepted a task, your name, number and task records are kept for admins in case of a dispute. Otherwise your name and number are erased.';

  @override
  String get becomeTasker => 'Become a tasker';

  @override
  String get becomeTaskerText =>
      'Earn money by completing errands. Apply, and an admin will call you before approving.';

  @override
  String get applyAgain => 'Apply again';

  @override
  String get applicationPending =>
      'Your application is under review. An admin will call you.';

  @override
  String get applicationRejected => 'Your application was not approved.';

  @override
  String get contactPhone => 'Number to call you on';

  @override
  String get availableDays => 'Days you can work';

  @override
  String get fromTime => 'From';

  @override
  String get toTime => 'To';

  @override
  String get taskTypes => 'Tasks you are willing to do';

  @override
  String get selectAtLeastOne => 'Choose at least one day and one task type';

  @override
  String get submitApplication => 'Send application';

  @override
  String get applicationSent => 'Application sent';

  @override
  String get daySat => 'Sat';

  @override
  String get daySun => 'Sun';

  @override
  String get dayMon => 'Mon';

  @override
  String get dayTue => 'Tue';

  @override
  String get dayWed => 'Wed';

  @override
  String get dayThu => 'Thu';

  @override
  String get dayFri => 'Fri';

  @override
  String get tabApplicants => 'Applicants';

  @override
  String get tabReports => 'Reports';

  @override
  String get noApplicants => 'No applications waiting.';

  @override
  String get noReports => 'No open reports.';

  @override
  String get approve => 'Approve';

  @override
  String get reject => 'Reject';

  @override
  String get statusCancelled => 'Cancelled';

  @override
  String get tabJobs => 'Jobs';

  @override
  String get noActiveJobs => 'No active jobs.';

  @override
  String get finishedJobs => 'Finished';

  @override
  String get people => 'People';

  @override
  String get customerLabel => 'Customer';

  @override
  String get taskerLabel => 'Tasker';

  @override
  String get noTasker => 'Not accepted by anyone';

  @override
  String get cancelledBy => 'Cancelled by';

  @override
  String get completedBy => 'Marked completed by';

  @override
  String get cancelRequest => 'Cancel request';

  @override
  String get cancelTask => 'Cancel task';

  @override
  String get markCompleted => 'Mark as completed';

  @override
  String get confirmCancel => 'Cancel this task? This cannot be undone.';

  @override
  String get confirmComplete =>
      'Mark this task as completed without the customer\'s confirmation? This cannot be undone.';

  @override
  String get goBack => 'Go back';

  @override
  String get cancelledByYou => 'You cancelled this task.';

  @override
  String get cancelledByCustomer => 'The customer cancelled this task.';

  @override
  String get cancelledByAdmin => 'An admin cancelled this task.';

  @override
  String get completedByAdmin => 'An admin marked this task as completed.';

  @override
  String get markResolved => 'Mark as resolved';

  @override
  String get resolvedReports => 'Resolved problems';

  @override
  String get resolvedBy => 'Resolved by';

  @override
  String get viewDetails => 'Details';

  @override
  String get reportSection => 'Report';

  @override
  String get reportedTask => 'Task';

  @override
  String get reporter => 'Reported by';

  @override
  String get reportedPerson => 'Against';

  @override
  String get deletedUser => 'Deleted account';

  @override
  String get partnerNoInterface =>
      'The partner interface is not available yet.';

  @override
  String get errorWrongOtp => 'That code is not correct';

  @override
  String get errorPhoneTaken => 'That number already has an account';

  @override
  String get errorWrongLogin => 'Wrong number or password';

  @override
  String get errorSignedOut => 'Please log in again';

  @override
  String get errorWrongPassword => 'Wrong password';

  @override
  String get errorActiveTasks => 'Finish your active tasks first';

  @override
  String get errorNotAllowed => 'You are not allowed to do that';

  @override
  String get errorTaskTaken => 'Someone else already took this task';

  @override
  String get errorChanged =>
      'This changed in the meantime. Please check and try again.';

  @override
  String get errorAlreadyReported => 'You already reported this task';

  @override
  String get errorNetwork => 'No connection to the server';

  @override
  String get errorGeneric => 'Something went wrong. Please try again.';

  @override
  String get addIdPhotos => 'Add all three ID photos';

  @override
  String get asCustomer => 'Your rating as a customer';

  @override
  String get asTasker => 'Your rating as a tasker';

  @override
  String get chat => 'Chat';

  @override
  String get chatClosed => 'This chat is closed.';

  @override
  String get chooseFromList => 'Choose a shop from the list';

  @override
  String get choosePhoto => 'Choose from gallery';

  @override
  String get choosePickup => 'Choose where to pick up and return';

  @override
  String get directionsToPickup => 'Directions to pickup';

  @override
  String get directionsToShop => 'Directions to the shop';

  @override
  String get errorNoArea => 'Set a home area or turn on follow me';

  @override
  String get errorInvalidImage =>
      'That photo could not be used. Try another one.';

  @override
  String get errorMaps => 'Maps are not available right now';

  @override
  String get followInBackground => 'Also while the app is closed';

  @override
  String get followMe => 'Follow me';

  @override
  String get followMeHint => 'Get offers near wherever you are';

  @override
  String get homeArea => 'Home area';

  @override
  String get idBack => 'ID back';

  @override
  String get idFront => 'ID front';

  @override
  String get idPhotos => 'ID photos';

  @override
  String get idPhotosHint =>
      'Both sides of your Jordanian ID, and a selfie holding it. Only admins see them.';

  @override
  String get idSelfie => 'Selfie with ID';

  @override
  String get noMessages => 'No messages yet';

  @override
  String get notSet => 'Not set';

  @override
  String get notesForAdmins => 'Notes for the admins';

  @override
  String get pickupLocation => 'Pickup and return';

  @override
  String get pickupPin => 'Pickup';

  @override
  String get pinSet => 'Pin set on the map';

  @override
  String get rateTitle => 'How did it go?';

  @override
  String get ratingNew => 'New';

  @override
  String get remove => 'Remove';

  @override
  String get saved => 'Saved';

  @override
  String get searchAddress => 'Search for an address';

  @override
  String get searchShops => 'Search partner shops';

  @override
  String get sendPhoto => 'Send a photo';

  @override
  String get sharingLocation => 'Sharing your location for your tasks';

  @override
  String get skip => 'Skip';

  @override
  String get starsForCustomer => 'Tasker gave the customer';

  @override
  String get starsForTasker => 'Customer gave the tasker';

  @override
  String get takePhoto => 'Take a photo';

  @override
  String get typeMessage => 'Message';

  @override
  String get usePin => 'Use this spot';

  @override
  String get workArea => 'Where you work';

  @override
  String get workSettings => 'Work settings';

  @override
  String get youRated => 'Your rating';

  @override
  String kilometres(String km) {
    return '$km km';
  }

  @override
  String radius(int km) {
    return 'Within $km km';
  }

  @override
  String ratingScore(String score, int count) {
    return '★ $score ($count)';
  }

  @override
  String roundTrip(String distance) {
    return 'Round trip: $distance';
  }

  @override
  String stars(num count) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.compact(
      locale: localeName,
    );
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString stars',
      one: '1 star',
    );
    return '$_temp0';
  }

  @override
  String get locationNeeded =>
      'Allow location access in your phone settings to use this';

  @override
  String taskerSeenAt(String time) {
    return 'Tasker location updated $time';
  }

  @override
  String get open => 'Open';

  @override
  String get submitRating => 'Submit';
}
