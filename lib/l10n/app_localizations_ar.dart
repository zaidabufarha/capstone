// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appName => 'مشاوير';

  @override
  String get switchLanguage => 'English';

  @override
  String get tabRequest => 'اطلب مساعدة';

  @override
  String get tabWork => 'العمل';

  @override
  String get tabSettings => 'الإعدادات';

  @override
  String get homeHeading => 'ما الذي تحتاج إلى إنجازه؟';

  @override
  String get myRequests => 'طلباتي';

  @override
  String get noRequests => 'لا توجد طلبات بعد. اختر فئة من الأعلى لإنشاء طلب.';

  @override
  String get newOffers => 'المهام المتاحة';

  @override
  String get noOffers => 'لا توجد مهام متاحة حالياً. تظهر المهام الجديدة هنا.';

  @override
  String get myJobs => 'مهامي';

  @override
  String get noJobs => 'تظهر هنا المهام التي تقبلها.';

  @override
  String get categoryExchange => 'تبديل غرض';

  @override
  String get categoryExchangeDescription =>
      'تبديل ملابس أو مشتريات أخرى في متجر';

  @override
  String get categoryRepair => 'إيصال للتصليح';

  @override
  String get categoryRepairDescription => 'أخذ غرض إلى محل تصليح وإحضار وصل';

  @override
  String get categoryFindItem => 'البحث عن غرض';

  @override
  String get categoryFindItemDescription =>
      'البحث في المتاجر القريبة عن غرض محدد';

  @override
  String get categoryCustom => 'مهمة مخصصة';

  @override
  String get categoryCustomDescription => 'صف أي مشوار آخر';

  @override
  String get fieldTitle => 'عنوان المهمة';

  @override
  String get fieldPlace => 'المتجر أو المكان';

  @override
  String get fieldItem => 'الغرض';

  @override
  String get fieldReplacement => 'البديل المطلوب';

  @override
  String get fieldProblem => 'ما الذي يحتاج إلى تصليح';

  @override
  String get fieldInstructions => 'التعليمات';

  @override
  String get fieldOutcome => 'متى تعتبر المهمة منجزة';

  @override
  String get fieldIfUnavailable => 'في حال عدم توفره';

  @override
  String get fieldPickupAddress => 'المبنى والطابق والوصف';

  @override
  String get fieldNotes => 'ملاحظات إضافية';

  @override
  String optionalField(String field) {
    return '$field (اختياري)';
  }

  @override
  String get requiredField => 'هذا الحقل مطلوب';

  @override
  String get preferredTime => 'الوقت المفضل';

  @override
  String get asSoonAsPossible => 'في أقرب وقت';

  @override
  String get schedule => 'تحديد موعد';

  @override
  String get timeInPast => 'اختر وقتاً في المستقبل';

  @override
  String get reviewButton => 'مراجعة الطلب';

  @override
  String get reviewTitle => 'المراجعة والدفع';

  @override
  String get serviceFee => 'رسوم الخدمة';

  @override
  String price(String amount) {
    return '$amount د.أ';
  }

  @override
  String get demoPayment => 'نسخة تجريبية: لن يتم خصم أي مبلغ.';

  @override
  String get payAndSend => 'ادفع وأرسل الطلب';

  @override
  String get requestSent => 'تم إرسال الطلب';

  @override
  String get statusOffered => 'متاح';

  @override
  String get statusAccepted => 'مقبول';

  @override
  String get statusInProgress => 'قيد التنفيذ';

  @override
  String get statusAwaitingConfirmation => 'بانتظار التأكيد';

  @override
  String get statusCompleted => 'مكتمل';

  @override
  String get youEarn => 'أجرك';

  @override
  String get progress => 'سير المهمة';

  @override
  String get accept => 'قبول';

  @override
  String get decline => 'رفض';

  @override
  String get startTask => 'بدء المهمة';

  @override
  String get resultNote => 'النتيجة';

  @override
  String get resultNoteHint => 'رقم الوصل، نتيجة التبديل، السعر الذي وجدته…';

  @override
  String get markDone => 'تم الإنجاز';

  @override
  String get waitingForCustomer => 'بانتظار تأكيد العميل.';

  @override
  String get waitingForTasker => 'بانتظار أن يقبل أحد المنفذين.';

  @override
  String get taskerAccepted => 'قبل أحد المنفذين طلبك.';

  @override
  String get taskerWorking => 'المنفذ يعمل على طلبك الآن.';

  @override
  String get confirmCompletion => 'تأكيد إنجاز المهمة';

  @override
  String get taskCompleted => 'اكتملت هذه المهمة.';

  @override
  String get taskGone => 'لم تعد هذه المهمة متاحة.';

  @override
  String get reportProblem => 'الإبلاغ عن مشكلة';

  @override
  String get reportReason => 'ماذا حدث؟';

  @override
  String get reportSent => 'تم إرسال البلاغ إلى المشرفين';

  @override
  String get alreadyReportedNote =>
      'لقد أبلغت عن هذه المهمة. سيراجعها أحد المشرفين.';

  @override
  String get send => 'إرسال';

  @override
  String get save => 'حفظ';

  @override
  String get cancel => 'إلغاء';

  @override
  String get logIn => 'تسجيل الدخول';

  @override
  String get logOut => 'تسجيل الخروج';

  @override
  String get createAccount => 'إنشاء حساب';

  @override
  String get fullName => 'الاسم الكامل';

  @override
  String get phoneNumber => 'رقم الهاتف';

  @override
  String get invalidPhone => 'أدخل رقم هاتف أردني، مثل 0791234567';

  @override
  String get password => 'كلمة المرور';

  @override
  String get currentPassword => 'كلمة المرور الحالية';

  @override
  String get newPassword => 'كلمة المرور الجديدة';

  @override
  String get confirmPassword => 'أعد كتابة كلمة المرور الجديدة';

  @override
  String get passwordsDontMatch => 'كلمتا المرور غير متطابقتين';

  @override
  String get shortPassword => 'استخدم 8 أحرف على الأقل';

  @override
  String get showPassword => 'إظهار كلمة المرور';

  @override
  String get sendCode => 'إرسال الرمز';

  @override
  String get verificationCode => 'رمز التحقق';

  @override
  String get demoCode => 'نسخة تجريبية: الرمز هو 123456.';

  @override
  String get changeDetails => 'تعديل البيانات';

  @override
  String get connecting => 'جارٍ الاتصال… قد يستغرق تشغيل الخادم دقيقة.';

  @override
  String get cantConnect => 'تعذر الوصول إلى الخادم.';

  @override
  String get retry => 'إعادة المحاولة';

  @override
  String get offline => 'لا يوجد اتصال. جارٍ المحاولة مجدداً…';

  @override
  String get language => 'اللغة';

  @override
  String get editName => 'تعديل الاسم';

  @override
  String get changePassword => 'تغيير كلمة المرور';

  @override
  String get passwordChanged => 'تم تغيير كلمة المرور';

  @override
  String get deleteAccount => 'حذف الحساب';

  @override
  String get deleteAccountWarning =>
      'لا يمكن التراجع عن ذلك. ستُحذف الطلبات المفتوحة. إذا سبق أن قُبل أحد طلباتك أو قبلت مهمة، فسيُحتفظ باسمك ورقمك وسجلات مهامك لدى المشرفين تحسباً لأي نزاع. وإلا فسيُمسح اسمك ورقمك.';

  @override
  String get becomeTasker => 'انضم كمنفذ مهام';

  @override
  String get becomeTaskerText =>
      'اكسب المال بإنجاز المشاوير. قدّم طلبك وسيتصل بك أحد المشرفين قبل الموافقة.';

  @override
  String get applyAgain => 'التقديم مجدداً';

  @override
  String get applicationPending => 'طلبك قيد المراجعة. سيتصل بك أحد المشرفين.';

  @override
  String get applicationRejected => 'لم تتم الموافقة على طلبك.';

  @override
  String get contactPhone => 'رقم للتواصل معك';

  @override
  String get availableDays => 'الأيام التي يمكنك العمل فيها';

  @override
  String get fromTime => 'من';

  @override
  String get toTime => 'إلى';

  @override
  String get taskTypes => 'المهام التي ترغب بتنفيذها';

  @override
  String get selectAtLeastOne => 'اختر يوماً واحداً ونوع مهمة واحداً على الأقل';

  @override
  String get submitApplication => 'إرسال الطلب';

  @override
  String get applicationSent => 'تم إرسال طلبك';

  @override
  String get daySat => 'السبت';

  @override
  String get daySun => 'الأحد';

  @override
  String get dayMon => 'الاثنين';

  @override
  String get dayTue => 'الثلاثاء';

  @override
  String get dayWed => 'الأربعاء';

  @override
  String get dayThu => 'الخميس';

  @override
  String get dayFri => 'الجمعة';

  @override
  String get tabApplicants => 'المتقدمون';

  @override
  String get tabReports => 'البلاغات';

  @override
  String get noApplicants => 'لا توجد طلبات بانتظار المراجعة.';

  @override
  String get noReports => 'لا توجد بلاغات مفتوحة.';

  @override
  String get approve => 'موافقة';

  @override
  String get reject => 'رفض';

  @override
  String get statusCancelled => 'ملغاة';

  @override
  String get tabJobs => 'المهام';

  @override
  String get noActiveJobs => 'لا توجد مهام حالية.';

  @override
  String get finishedJobs => 'المنتهية';

  @override
  String get people => 'الأشخاص';

  @override
  String get customerLabel => 'العميل';

  @override
  String get taskerLabel => 'المنفذ';

  @override
  String get noTasker => 'لم يقبلها أحد';

  @override
  String get cancelledBy => 'تم الإلغاء بواسطة';

  @override
  String get completedBy => 'تم تحديدها كمكتملة بواسطة';

  @override
  String get cancelRequest => 'إلغاء الطلب';

  @override
  String get cancelTask => 'إلغاء المهمة';

  @override
  String get markCompleted => 'تحديد كمكتملة';

  @override
  String get confirmCancel =>
      'هل تريد إلغاء هذه المهمة؟ لا يمكن التراجع عن ذلك.';

  @override
  String get confirmComplete =>
      'هل تريد تحديد هذه المهمة كمكتملة دون تأكيد العميل؟ لا يمكن التراجع عن ذلك.';

  @override
  String get goBack => 'رجوع';

  @override
  String get cancelledByYou => 'لقد ألغيت هذه المهمة.';

  @override
  String get cancelledByCustomer => 'ألغى العميل هذه المهمة.';

  @override
  String get cancelledByAdmin => 'ألغى أحد المشرفين هذه المهمة.';

  @override
  String get completedByAdmin => 'حدد أحد المشرفين هذه المهمة كمكتملة.';

  @override
  String get markResolved => 'تحديد كمحلول';

  @override
  String get resolvedReports => 'المشاكل المحلولة';

  @override
  String get resolvedBy => 'تم الحل بواسطة';

  @override
  String get viewDetails => 'التفاصيل';

  @override
  String get reportSection => 'البلاغ';

  @override
  String get reportedTask => 'المهمة';

  @override
  String get reporter => 'مقدم البلاغ';

  @override
  String get reportedPerson => 'المبلَّغ عنه';

  @override
  String get deletedUser => 'حساب محذوف';

  @override
  String get partnerNoInterface => 'واجهة الشركاء غير متاحة بعد.';

  @override
  String get errorWrongOtp => 'الرمز غير صحيح';

  @override
  String get errorPhoneTaken => 'يوجد حساب بهذا الرقم';

  @override
  String get errorWrongLogin => 'رقم الهاتف أو كلمة المرور غير صحيحة';

  @override
  String get errorSignedOut => 'يرجى تسجيل الدخول مجدداً';

  @override
  String get errorWrongPassword => 'كلمة المرور غير صحيحة';

  @override
  String get errorActiveTasks => 'أنهِ مهامك الجارية أولاً';

  @override
  String get errorNotAllowed => 'غير مسموح لك بذلك';

  @override
  String get errorTaskTaken => 'أخذ شخص آخر هذه المهمة';

  @override
  String get errorChanged => 'حدث تغيير في هذه الأثناء. تحقق وحاول مجدداً.';

  @override
  String get errorAlreadyReported => 'لقد أبلغت عن هذه المهمة مسبقاً';

  @override
  String get errorNetwork => 'لا يوجد اتصال بالخادم';

  @override
  String get errorGeneric => 'حدث خطأ ما. حاول مجدداً.';

  @override
  String get addIdPhotos => 'أضف صور الهوية الثلاث';

  @override
  String get asCustomer => 'تقييمك كعميل';

  @override
  String get asTasker => 'تقييمك كمنفّذ';

  @override
  String get chat => 'المحادثة';

  @override
  String get chatClosed => 'هذه المحادثة مغلقة.';

  @override
  String get chooseFromList => 'اختر متجراً من القائمة';

  @override
  String get choosePhoto => 'اختر من المعرض';

  @override
  String get choosePickup => 'اختر مكان الاستلام والتسليم';

  @override
  String get directionsToPickup => 'الاتجاهات إلى مكان الاستلام';

  @override
  String get directionsToShop => 'الاتجاهات إلى المتجر';

  @override
  String get errorNoArea => 'حدد منطقة السكن أو فعّل تتبّع موقعي';

  @override
  String get errorInvalidImage => 'تعذّر استخدام هذه الصورة. جرّب صورة أخرى.';

  @override
  String get errorMaps => 'الخرائط غير متاحة حالياً';

  @override
  String get followInBackground => 'حتى عندما يكون التطبيق مغلقاً';

  @override
  String get followMe => 'تتبّع موقعي';

  @override
  String get followMeHint => 'استلم عروضاً قريبة من مكانك الحالي';

  @override
  String get homeArea => 'منطقة السكن';

  @override
  String get idBack => 'خلف الهوية';

  @override
  String get idFront => 'وجه الهوية';

  @override
  String get idPhotos => 'صور الهوية';

  @override
  String get idPhotosHint =>
      'وجهَي هويتك الأردنية وصورة شخصية وأنت تحملها. يراها المشرفون فقط.';

  @override
  String get idSelfie => 'صورة شخصية مع الهوية';

  @override
  String get noMessages => 'لا توجد رسائل بعد';

  @override
  String get notSet => 'غير محدد';

  @override
  String get notesForAdmins => 'ملاحظات للمشرفين';

  @override
  String get pickupLocation => 'مكان الاستلام والتسليم';

  @override
  String get pickupPin => 'الاستلام';

  @override
  String get pinSet => 'تم تحديد الموقع على الخريطة';

  @override
  String get rateTitle => 'كيف كانت التجربة؟';

  @override
  String get ratingNew => 'جديد';

  @override
  String get remove => 'إزالة';

  @override
  String get saved => 'تم الحفظ';

  @override
  String get searchAddress => 'ابحث عن عنوان';

  @override
  String get searchShops => 'ابحث في المتاجر الشريكة';

  @override
  String get sendPhoto => 'أرسل صورة';

  @override
  String get sharingLocation => 'تتم مشاركة موقعك لمهامك';

  @override
  String get skip => 'تخطّي';

  @override
  String get starsForCustomer => 'تقييم المنفّذ للعميل';

  @override
  String get starsForTasker => 'تقييم العميل للمنفّذ';

  @override
  String get takePhoto => 'التقط صورة';

  @override
  String get typeMessage => 'رسالة';

  @override
  String get usePin => 'استخدم هذا الموقع';

  @override
  String get workArea => 'مكان العمل';

  @override
  String get workSettings => 'إعدادات العمل';

  @override
  String get youRated => 'تقييمك';

  @override
  String kilometres(String km) {
    return '$km كم';
  }

  @override
  String radius(int km) {
    return 'ضمن $km كم';
  }

  @override
  String ratingScore(String score, int count) {
    return '★ $score ($count)';
  }

  @override
  String roundTrip(String distance) {
    return 'ذهاباً وإياباً: $distance';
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
      other: '$countString نجمة',
      few: '$countString نجوم',
      two: 'نجمتان',
      one: 'نجمة واحدة',
    );
    return '$_temp0';
  }

  @override
  String get locationNeeded =>
      'اسمح بالوصول إلى الموقع من إعدادات هاتفك لاستخدام هذه الميزة';

  @override
  String taskerSeenAt(String time) {
    return 'آخر تحديث لموقع المنفّذ $time';
  }

  @override
  String get open => 'فتح';

  @override
  String get submitRating => 'إرسال';
}
