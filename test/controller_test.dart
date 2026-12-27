import 'package:fieldnote/api.dart';
import 'package:fieldnote/controller.dart';
import 'package:fieldnote/model.dart';
import 'package:fieldnote/store.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late MemoryStore store;
  late DemoInspectionApi api;
  late FieldController controller;
  const job = 'FN-1024';
  setUp(() async {
    store = MemoryStore();
    api = DemoInspectionApi(store);
    controller = FieldController(store, api);
    await controller.initialize();
  });
  tearDown(() => controller.dispose());

  test('offline save survives restart and sync removes queue', () async {
    await controller.setOnline(false);
    await controller.submit(job, 3, 'PASS', '');
    expect(controller.pending(job), isNotNull);
    expect((await api.fetch(job)).version, 1);
    final reopened = FieldController(store, DemoInspectionApi(store));
    await reopened.initialize();
    expect(reopened.state.online, false);
    expect(reopened.pending(job)!.operationId,
        controller.pending(job)!.operationId);
    await reopened.setOnline(true);
    await reopened.sync();
    expect(reopened.state.queue, isEmpty);
    expect(reopened.state.jobs.first.result, 'PASS');
    expect((await api.fetch(job)).version, 2);
    reopened.dispose();
  });
  test('lost acknowledgement retries exactly once', () async {
    api.loseNextAck = true;
    await controller.submit(job, 3, 'PASS', 'Clear');
    expect(controller.pending(job), isNotNull);
    expect((await api.fetch(job)).version, 2);
    final reopened = FieldController(store, DemoInspectionApi(store));
    await reopened.initialize();
    await reopened.sync();
    expect(reopened.state.queue, isEmpty);
    expect((await api.fetch(job)).version, 2);
    expect(reopened.state.jobs.first.note, 'Clear');
    reopened.dispose();
  });
  test('network failure retains op for safe retry', () async {
    api.failNext = true;
    await controller.submit(job, 3, 'PASS', '');
    expect(controller.pending(job), isNotNull);
    expect((await api.fetch(job)).version, 1);
    await controller.sync();
    expect(controller.pending(job), isNull);
    expect((await api.fetch(job)).version, 2);
  });
  test('remote change is held as conflict and explicit local choice rebases',
      () async {
    await controller.setOnline(false);
    await controller.submit(job, 3, 'ISSUE', 'Synthetic leak');
    await controller.injectConflict(job);
    await controller.setOnline(true);
    await controller.sync();
    expect(controller.pending(job)!.conflict, true);
    expect(controller.state.jobs.first.note, 'Synthetic remote inspection');
    final op = controller.pending(job)!.operationId;
    await controller.sync();
    expect((await api.fetch(job)).version, 2);
    await controller.resolve(op, keepLocal: true);
    expect(controller.state.queue, isEmpty);
    expect((await api.fetch(job)).version, 3);
    expect((await api.fetch(job)).note, 'Synthetic leak');
  });
  test('a second server change during conflict review is not overwritten',
      () async {
    await controller.setOnline(false);
    await controller.submit(job, 3, 'ISSUE', 'Synthetic issue');
    await controller.injectConflict(job);
    await controller.setOnline(true);
    await controller.sync();
    final id = controller.pending(job)!.operationId;
    await api.simulateServerChange(job);
    await controller.resolve(id, keepLocal: true);
    expect(controller.pending(job)!.conflict, true);
    expect((await api.fetch(job)).version, 3);
    expect(controller.state.jobs.first.version, 3);
    await controller.resolve(id, keepLocal: true);
    expect(controller.state.queue, isEmpty);
    expect((await api.fetch(job)).version, 4);
  });
  test('accept remote version removes conflicted queue entry without writing',
      () async {
    await controller.setOnline(false);
    await controller.submit(job, 3, 'ISSUE', 'Synthetic issue');
    await controller.injectConflict(job);
    await controller.setOnline(true);
    await controller.sync();
    final id = controller.pending(job)!.operationId;
    await controller.resolve(id, keepLocal: false);
    expect(controller.state.queue, isEmpty);
    expect(controller.state.jobs.first.result, 'PASS');
    expect((await api.fetch(job)).version, 2);
  });
  test('incomplete checks and issue without note rejected', () async {
    await controller.setOnline(false);
    await controller.submit(job, 2, 'PASS', '');
    await controller.submit(job, 3, 'ISSUE', ' ');
    expect(controller.state.queue, isEmpty);
    expect(controller.state.sequence, 0);
  });
  test('duplicate submission and repeat sync do not apply extra revisions',
      () async {
    await controller.setOnline(false);
    await controller.submit(job, 3, 'PASS', '');
    await controller.submit(job, 3, 'PASS', '');
    expect(controller.state.queue, hasLength(1));
    await controller.setOnline(true);
    await controller.sync();
    await controller.submit(job, 3, 'PASS', '');
    await controller.sync();
    expect((await api.fetch(job)).version, 2);
  });
  test('separate jobs sync independently even with one conflict', () async {
    await controller.setOnline(false);
    await controller.submit(job, 3, 'PASS', '');
    await controller.submit('FN-1025', 3, 'ISSUE', 'Synthetic indicator');
    await controller.injectConflict(job);
    await controller.setOnline(true);
    await controller.sync();
    expect(controller.state.queue, hasLength(1));
    expect(controller.pending(job)!.conflict, true);
    expect((await api.fetch('FN-1025')).result, 'ISSUE');
  });
  test('snapshot decoder rejects incompatible schema', () {
    expect(() => Snapshot.decode('{"schema":2}'), throwsFormatException);
  });
  test('malformed local record not silently reset', () async {
    await store.write(FieldController.key, 'invalid json');
    final failed = FieldController(store, api);
    await failed.initialize();
    expect(failed.ready, false);
    expect(failed.loadError, isNotNull);
    expect(await store.read(FieldController.key), 'invalid json');
    failed.dispose();
  });
}
