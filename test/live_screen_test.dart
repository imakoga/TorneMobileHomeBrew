/// Live viewing screen tests (plan 95): the band tabs
/// (Discord request, 2026-11-21) switch which band's channels
/// are listed, and the programme guide's subchannel switch
/// applies to this list too.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tmhb/app/providers.dart';
import 'package:tmhb/app/state.dart';
import 'package:tmhb/core/core.dart';
import 'package:tmhb/ui/live_screen.dart';

const _reg = RegisteredNasne(
  host: '192.0.2.1',
  udn: 'uuid:test',
  friendlyName: 'nasne',
  macAddr: '00:11:22:33:44:55',
);
const _otherReg = RegisteredNasne(
  host: '192.0.2.2',
  udn: 'uuid:other',
  friendlyName: 'other nasne',
  macAddr: '00:11:22:33:44:66',
);

LiveChannel _channel(
  String band,
  String name, {
  int? networkId,
  int? transportStreamId,
  int? serviceId,
}) => LiveChannel(
  id: '0/video/LiveTuner/$band/ch?name=$name',
  bandId: '0/video/LiveTuner/$band',
  networkId: networkId,
  transportStreamId: transportStreamId,
  serviceId: serviceId,
  channelName: name,
  programTitle: '$name の番組',
);

final _bands = [
  LiveBand(
    containerId: '0/video/LiveTuner/DTTB',
    title: '地上デジタル',
    channels: [
      _channel(
        'DTTB',
        '地デジ本局',
        networkId: 10,
        transportStreamId: 10,
        serviceId: 100,
      ),
      _channel(
        'DTTB',
        '地デジサブ局',
        networkId: 10,
        transportStreamId: 10,
        serviceId: 101,
      ),
      _channel(
        'DTTB',
        '地デジ他局',
        networkId: 10,
        transportStreamId: 11,
        serviceId: 200,
      ),
    ],
  ),
  LiveBand(
    containerId: '0/video/LiveTuner/BS',
    title: 'ＢＳデジタル',
    channels: [
      _channel(
        'BS',
        'BS本局',
        networkId: 4,
        transportStreamId: 1,
        serviceId: 101,
      ),
      _channel(
        'BS',
        'BSサブ局',
        networkId: 4,
        transportStreamId: 1,
        serviceId: 102,
      ),
    ],
  ),
  LiveBand(
    containerId: '0/video/LiveTuner/CS',
    title: '１１０度ＣＳ',
    channels: [
      _channel('CS', 'CS局', networkId: 6, transportStreamId: 1, serviceId: 300),
    ],
  ),
];

Future<void> _pumpLive(
  WidgetTester tester, {
  List<LiveBand>? bands,
  List<RegisteredNasne> registrations = const [_reg],
  List<LiveBand> Function(RegisteredNasne)? bandsForDevice,
  InMemoryKeyValueStore? keyValues,
}) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        registrationStoreProvider.overrideWithValue(
          InMemoryRegistrationStore(registrations),
        ),
        liveChannelsProvider.overrideWith(
          (ref, r) async => bandsForDevice?.call(r) ?? bands ?? _bands,
        ),
        keyValueStoreProvider.overrideWithValue(
          keyValues ?? InMemoryKeyValueStore(),
        ),
      ],
      child: const MaterialApp(home: LiveScreen()),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
  await tester.pump();
}

void main() {
  group('liveBandTabLabel', () {
    test('short labels for the measured bands, device title otherwise', () {
      LiveBand band(String id, String title) =>
          LiveBand(containerId: id, title: title, channels: const []);
      expect(liveBandTabLabel(band('0/video/LiveTuner/DTTB', '地上デジタル')), '地デジ');
      expect(liveBandTabLabel(band('0/video/LiveTuner/BS', 'ＢＳデジタル')), 'BS');
      expect(liveBandTabLabel(band('0/video/LiveTuner/CS', '１１０度ＣＳ')), 'CS');
      expect(
        liveBandTabLabel(band('0/video/LiveTuner/XX', 'その他バンド')),
        'その他バンド',
      );
    });
  });

  group('live screen band tabs', () {
    testWidgets('viewing source starts selected and can be changed', (
      tester,
    ) async {
      await _pumpLive(
        tester,
        registrations: const [_reg, _otherReg],
        bandsForDevice: (reg) => [
          LiveBand(
            containerId: '0/video/LiveTuner/DTTB',
            title: '地上デジタル',
            channels: [
              _channel(
                'DTTB',
                reg.host == _reg.host ? '1台目' : '2台目',
                networkId: 1,
                transportStreamId: 1,
                serviceId: 1,
              ),
            ],
          ),
        ],
      );
      expect(find.text('1台目'), findsOneWidget);
      expect(find.text('2台目'), findsNothing);
      await tester.tap(find.byTooltip('視聴する nasne を選択'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('other nasne (192.0.2.2)').last);
      await tester.pumpAndSettle();
      expect(find.text('1台目'), findsNothing);
      expect(find.text('2台目'), findsOneWidget);
    });

    testWidgets(
      'a channel on another nasne is shown but not played there silently',
      (tester) async {
        await _pumpLive(
          tester,
          registrations: const [_reg, _otherReg],
          bandsForDevice: (reg) => [
            LiveBand(
              containerId: '0/video/LiveTuner/DTTB',
              title: '地上デジタル',
              channels: [
                _channel('DTTB', reg.host == _reg.host ? '1台目の局' : '2台目の局'),
              ],
            ),
          ],
        );
        expect(find.text('1台目の局'), findsOneWidget);
        expect(find.text('2台目の局'), findsOneWidget);
        await tester.tap(find.text('2台目の局'));
        await tester.pump();
        expect(find.text('このチャンネルを見るには視聴先を変更してください'), findsOneWidget);
        expect(find.byType(LiveChannelDetailPage), findsNothing);
      },
    );

    testWidgets('a failed nasne is named and does not become an empty result', (
      tester,
    ) async {
      await _pumpLive(
        tester,
        registrations: const [_reg, _otherReg],
        bandsForDevice: (reg) {
          if (reg.host == _otherReg.host) throw StateError('unavailable');
          return [];
        },
      );
      expect(
        find.textContaining('other nasne (192.0.2.2) のチャンネルを取得できません'),
        findsOneWidget,
      );
      expect(find.text('取得できなかった nasne があります'), findsOneWidget);
      expect(find.text('視聴可能なチャンネルがありません'), findsNothing);
    });

    testWidgets('tabs switch which band is listed', (tester) async {
      await _pumpLive(tester);

      // Terrestrial first; the subchannel is hidden by the
      // default-off switch, the other bands are behind tabs.
      expect(find.text('地デジ本局'), findsOneWidget);
      expect(find.text('地デジ他局'), findsOneWidget);
      expect(find.text('BS本局'), findsNothing);
      expect(find.text('CS局'), findsNothing);

      await tester.tap(find.text('BS'));
      await tester.pump();
      expect(find.text('BS本局'), findsOneWidget);
      expect(find.text('地デジ本局'), findsNothing);

      await tester.tap(find.text('CS'));
      await tester.pump();
      expect(find.text('CS局'), findsOneWidget);
      expect(find.text('BS本局'), findsNothing);
    });

    testWidgets('the subchannel switch applies to the live list', (
      tester,
    ) async {
      await _pumpLive(tester);
      expect(find.text('地デジサブ局'), findsNothing);
      expect(find.text('BSサブ局'), findsNothing);

      final keyValues = InMemoryKeyValueStore();
      await keyValues.write('epg_show_subchannels', 'true');
      await _pumpLive(tester, keyValues: keyValues);
      expect(find.text('地デジサブ局'), findsOneWidget);

      await tester.tap(find.text('BS'));
      await tester.pump();
      expect(find.text('BSサブ局'), findsOneWidget);
    });

    testWidgets('a single band shows its channels without tabs', (
      tester,
    ) async {
      await _pumpLive(tester, bands: [_bands.first]);
      expect(find.byType(SegmentedButton<String>), findsNothing);
      expect(find.text('地デジ本局'), findsOneWidget);
    });
  });
}
