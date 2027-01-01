import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tatlu_quran/core/audio/audio_error_message.dart';

void main() {
  test('distinguishes network failures from generic playback failures', () {
    expect(
      audioPlaybackErrorMessage(const SocketException('offline')),
      contains('خادم التلاوة'),
    );
    expect(
      audioPlaybackErrorMessage(TimeoutException('slow')),
      contains('وقتًا طويلًا'),
    );
    expect(
      audioPlaybackErrorMessage(PlatformException(code: 'decoder')),
      contains('decoder'),
    );
    expect(
      audioPlaybackErrorMessage(StateError('unexpected')),
      contains('اختر قارئًا آخر'),
    );
  });
}
