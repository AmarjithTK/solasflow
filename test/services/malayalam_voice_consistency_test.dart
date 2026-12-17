import 'package:flutter_test/flutter_test.dart';

import 'package:solasflow/services/malayalam_tts_service.dart';
import 'package:solasflow/services/voice_session_manager.dart';

void main() {
  test('every studio voice resolves to its own exact id', () {
    for (final voice in MalayalamTtsService.voices) {
      expect(
        MalayalamTtsService.resolveVoiceId(voice),
        voice['id'],
        reason: '${voice['name']} must not be remapped to another voice',
      );
    }
  });

  test('clock hour and minute clips always use the same voice folder', () {
    final service = MalayalamTtsService();
    final session = VoiceSessionManager();
    final text = service.clockAnnouncement(DateTime(2026, 1, 1, 17, 15));
    expect(text, contains('5'));
    expect(text, contains('15'));

    for (var i = 0; i < 8; i++) {
      final chosen = session.resolveVoiceForAnnouncement(
        voices: MalayalamTtsService.voices
            .map((v) => Map<String, dynamic>.from(v))
            .toList(growable: false),
        voiceListMode: 'malayalam',
        favoriteVoiceName: null,
        favoriteVoiceLocale: null,
        isMalayalam: true,
        fallbackResolver: () => MalayalamTtsService.defaultVoice(),
      );
      expect(chosen, isNotNull);
      final voiceId = MalayalamTtsService.resolveVoiceId(chosen);
      final clips = service.resolveAudioClips(text, voiceId: voiceId);
      expect(clips, isNotNull);
      expect(clips, hasLength(2));
      for (final clip in clips!) {
        expect(clip, startsWith('audio/malayalam/$voiceId/'));
      }
    }
  });
}
