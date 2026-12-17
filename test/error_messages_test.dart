/// User-facing error wording tests (plan 86, plan 85 item 9):
/// the plain messages carry no transport codes, the next-step
/// guidance is offered per failure kind, the diagnostic
/// classification is formatted for the detail section, and
/// the playback error dialog leads with the plain wording
/// with the classification collapsed away.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:tmhb/core/core.dart';
import 'package:tmhb/ui/error_messages.dart';

void main() {
  group('userMessageForError carries no transport codes', () {
    test('http / webapi / soapFault messages are plain', () {
      expect(
        userMessageForError(NasneError.http(514, 'webapi:/x')),
        'nasne からエラーが返りました。',
      );
      expect(
        userMessageForError(NasneError.webapi(1234, 'webapi:/x')),
        'nasne がエラーを返しました。',
      );
      expect(
        userMessageForError(
          NasneError.soapFault(errorCode: '500', source: 'soap:X'),
        ),
        '操作に失敗しました。',
      );
    });

    test('a protected-title refusal (877) names the protection', () {
      expect(
        userMessageForError(
          NasneError.soapFault(errorCode: '877', source: 'soap:X_DeleteTitle'),
        ),
        'このタイトルは保護されているため削除できません。',
      );
    });

    test('a tuner-busy refusal (511) names the busy tuner', () {
      final error = NasneError.http(511, 'dtcp:http');
      expect(isTunerBusyError(error), isTrue);
      expect(userMessageForError(error), 'nasne のチューナーが現在使用中です。');
      expect(
        errorNextStepForError(error),
        '他の視聴や録画が終わると再生できます。少し待ってからもう一度お試しください。',
      );
    });

    test('other http statuses are not the tuner-busy error', () {
      expect(isTunerBusyError(NasneError.http(512, 'dtcp:http')), isFalse);
      expect(isTunerBusyError(NasneError.http(503, 'dtcp:http')), isFalse);
      expect(isTunerBusyError(NasneError.unreachable('dtcp:http')), isFalse);
    });
  });

  group('errorNextStepForError', () {
    test('unreachable points at power and the same network', () {
      final step = errorNextStepForError(NasneError.unreachable('webapi:/x'));
      expect(step, isNotNull);
      expect(step, contains('同じ Wi-Fi'));
      expect(step, contains('もう一度お試しください'));
    });

    test('device-side failures suggest waiting and retrying', () {
      for (final error in [
        NasneError.http(500, 'webapi:/x'),
        NasneError.webapi(1, 'webapi:/x'),
        NasneError.soapFault(errorCode: '500', source: 'soap:X'),
      ]) {
        expect(errorNextStepForError(error), contains('しばらく待ってから'));
      }
    });

    test('parse failure suggests an app restart when stuck', () {
      expect(
        errorNextStepForError(NasneError.parse('webapi:/x')),
        contains('アプリを再起動'),
      );
    });

    test('nothing is added where no action helps', () {
      expect(errorNextStepForError(NasneError.validation('ui', '詳細')), isNull);
      expect(errorNextStepForError(NasneError.unsupported('ui')), isNull);
      expect(errorNextStepForError(Exception('x')), isNull);
    });
  });

  group('errorDetailText', () {
    test('formats category, source, code and detail', () {
      expect(
        errorDetailText(NasneError.http(514, 'webapi:/x')),
        '分類: http / 発生元: webapi:/x / コード: 514\n詳細: HTTP 514',
      );
    });

    test('omits the parts an error does not have', () {
      expect(
        errorDetailText(NasneError.unsupported('dtcp:start')),
        '分類: unsupported / 発生元: dtcp:start',
      );
    });
  });
}
