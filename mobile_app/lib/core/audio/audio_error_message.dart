import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:just_audio/just_audio.dart';

/// Converts low-level playback failures into useful, non-misleading Arabic
/// messages without exposing full exception details to the user.
String audioPlaybackErrorMessage(Object error) {
  if (error is PlayerException) {
    final code = error.code.trim();
    return code.isEmpty
        ? 'تعذّر تشغيل التلاوة. قد يكون ملف الصوت غير متاح أو رفض الخادم الطلب.'
        : 'تعذّر تشغيل التلاوة (رمز الخطأ: $code). قد يكون ملف الصوت غير متاح أو رفض الخادم الطلب.';
  }
  if (error is SocketException || error is HttpException) {
    return 'تعذّر الوصول إلى خادم التلاوة. تحقق من الاتصال أو جرّب قارئًا آخر.';
  }
  if (error is TimeoutException) {
    return 'استغرق تحميل التلاوة وقتًا طويلًا. حاول مجددًا أو اختر قارئًا آخر.';
  }
  if (error is PlatformException) {
    final code = error.code.trim();
    return code.isEmpty
        ? 'حدث خطأ في مشغل الصوت. حاول مجددًا.'
        : 'حدث خطأ في مشغل الصوت (رمز الخطأ: $code).';
  }
  return 'تعذّر تشغيل التلاوة. جرّب مجددًا أو اختر قارئًا آخر.';
}
