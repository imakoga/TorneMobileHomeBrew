import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tmhb/app/providers.dart';
import 'package:tmhb/core/core.dart';
import 'package:tmhb/ui/settings_screen.dart';

void main() {
  testWidgets('settings omit playback and credential controls', (tester) async {
    tester.view.physicalSize = const Size(1200, 4000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final container = ProviderContainer(
      overrides: [
        registrationStoreProvider.overrideWithValue(
          InMemoryRegistrationStore(const []),
        ),
      ],
    );
    addTearDown(container.dispose);
    await container.read(debugSettingsProvider.notifier).setMaster(true);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: SettingsScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('ネットワーク'), findsOneWidget);
    expect(find.text('再生'), findsNothing);
    expect(find.text('再生画質'), findsNothing);
    expect(find.text('DTCP-IP 資格情報'), findsNothing);
    expect(find.text('ニコニコ実況'), findsNothing);
  });
}
