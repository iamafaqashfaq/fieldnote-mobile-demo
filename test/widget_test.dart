import 'package:fieldnote/api.dart';
import 'package:fieldnote/controller.dart';
import 'package:fieldnote/main.dart';
import 'package:fieldnote/store.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('mobile user completes an offline inspection and syncs it',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final store = MemoryStore();
    final controller = FieldController(store, DemoInspectionApi(store));
    await controller.initialize();
    await tester.pumpWidget(FieldnoteApp(controller: controller));
    await tester.pumpAndSettle();
    expect(find.text('Today’s inspections'), findsOneWidget);
    await tester.tap(find.byKey(const Key('connection')));
    await tester.pumpAndSettle();
    expect(find.text('Offline'), findsOneWidget);
    await tester.tap(find.text('Circulation pump 04'));
    await tester.pumpAndSettle();
    final save = find.byKey(const Key('saveInspection'));
    final scrollable = find
        .descendant(
            of: find.byKey(const Key('inspectionList')),
            matching: find.byType(Scrollable))
        .first;
    await tester.scrollUntilVisible(save, 200, scrollable: scrollable);
    expect(tester.widget<FilledButton>(save).onPressed, isNull);
    await tester.scrollUntilVisible(find.byKey(const Key('check0')), -200,
        scrollable: scrollable);
    for (var i = 0; i < 3; i++) {
      await tester.ensureVisible(find.byKey(Key('check$i')));
      await tester.tap(find.byKey(Key('check$i')));
      await tester.pumpAndSettle();
    }
    await tester.scrollUntilVisible(save, 200, scrollable: scrollable);
    expect(tester.widget<FilledButton>(save).onPressed, isNotNull);
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(controller.state.queue, hasLength(1));
    await tester.tap(find.text('Sync queue').first);
    await tester.pumpAndSettle();
    expect(find.text('Your result: PASS'), findsOneWidget);
    await tester.tap(find.byKey(const Key('connection')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('syncNow')));
    await tester.pumpAndSettle();
    expect(find.text('All caught up'), findsOneWidget);
    expect(controller.state.queue, isEmpty);
    expect(controller.state.jobs.first.result, 'PASS');
    expect(tester.takeException(), isNull);
  });
}
