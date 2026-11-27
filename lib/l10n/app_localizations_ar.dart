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
  String get homeHeading => 'ما الذي تحتاج إلى إنجازه؟';

  @override
  String get myRequests => 'طلباتي';

  @override
  String get noRequests => 'لا توجد طلبات بعد. اختر فئة من الأعلى لإنشاء طلب.';

  @override
  String get newOffers => 'عروض جديدة';

  @override
  String get noOffers =>
      'لا توجد عروض حالياً. تظهر هنا الطلبات المرسلة من تبويب «اطلب مساعدة».';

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
  String get fieldPickupAddress => 'عنوان الاستلام';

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
  String price(int amount) {
    return '$amount د.أ';
  }

  @override
  String get demoPayment => 'نسخة تجريبية: لن يتم خصم أي مبلغ.';

  @override
  String get payAndSend => 'ادفع وأرسل الطلب';

  @override
  String get requestSent => 'تم إرسال الطلب إلى منفذ مهام';

  @override
  String get statusOffered => 'تم إرسال العرض';

  @override
  String get statusDeclined => 'مرفوض';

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
  String get updateOrResult => 'تحديث أو النتيجة النهائية';

  @override
  String get sendUpdate => 'إرسال تحديث';

  @override
  String get updateSent => 'تم إرسال التحديث';

  @override
  String get waitingForCustomer => 'بانتظار تأكيد العميل.';

  @override
  String get waitingForTasker => 'بانتظار أن يقبل أحد المنفذين.';

  @override
  String get sendToAnother => 'إرسال إلى منفذ آخر';

  @override
  String get taskerAccepted => 'قبل أحد المنفذين طلبك.';

  @override
  String get taskerWorking => 'المنفذ يعمل على طلبك الآن.';

  @override
  String get confirmCompletion => 'تأكيد إنجاز المهمة';

  @override
  String get taskCompleted => 'اكتملت هذه المهمة.';
}
