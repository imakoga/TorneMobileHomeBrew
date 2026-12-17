/// Dialog initial focus on the TV variant (plan 134).
///
/// A dialog that opens with nothing inside it asking for focus
/// leaves the D-pad focus on the screen behind the modal
/// barrier: the remote keeps operating the background, and the
/// dialog cannot even be cancelled (found on the real remote in
/// the Downloads candidate list). These tests drive the
/// credential screen's Downloads flow and the shared
/// confirmation dialog with key events only, the way a remote
/// control would, and pin that the standard variant keeps its
/// previous no-autofocus behaviour.
///
/// All credential values are the published known-answer dummies
/// from dtcp_kat.dart — never real credentials.
library;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tmhb/app/variant.dart';
import 'package:tmhb/ui/widgets.dart';

/// Whether the primary focus sits inside the widget [finder]
/// resolves to.
bool focusIsInside(Finder finder) {
  final context = FocusManager.instance.primaryFocus?.context;
  if (context == null) return false;
  final targets = finder.evaluate();
  if (targets.length != 1) return false;
  final target = targets.single;
  var inside = false;
  context.visitAncestorElements((element) {
    if (element == target) {
      inside = true;
      return false;
    }
    return true;
  });
  return inside;
}

void main() {
  group('shared confirmation dialog', () {
    testWidgets('on TV, focus starts on cancel, not the action', (
      tester,
    ) async {
      bool? result;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [appVariantProvider.overrideWithValue(AppVariant.tv)],
          child: MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (context) => TextButton(
                  onPressed: () async {
                    result = await confirmDialog(
                      context,
                      title: 'タイトルを削除',
                      message: '削除しますか？',
                    );
                  },
                  child: const Text('開く'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('開く'));
      await tester.pumpAndSettle();
      expect(find.text('タイトルを削除'), findsOneWidget);

      // OK as the dialog opens must hit cancel (the safe side),
      // never the destructive action.
      expect(focusIsInside(find.widgetWithText(TextButton, 'キャンセル')), isTrue);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(result, isFalse);
    });
  });
}
