import '../lib/api.dart';
import '../lib/model.dart';
import '../lib/store.dart';

void check(bool condition, String message) {
  if (!condition) throw StateError(message);
}

Future<void> main() async {
  final store = MemoryStore();
  final api = DemoInspectionApi(store);
  const first = Mutation(
    operationId: 'synthetic-1',
    jobId: 'FN-1024',
    baseVersion: 1,
    result: 'ISSUE',
    note: 'Synthetic issue',
  );
  api.loseNextAck = true;
  try {
    await api.submit(first);
    throw StateError('Acknowledgement loss not simulated');
  } on NetworkFailure {
    check((await api.fetch(first.jobId)).version == 2, 'Write not durable');
  }
  final reopened = DemoInspectionApi(store);
  final repeated = await reopened.submit(first);
  check(repeated is Accepted && repeated.job.version == 2,
      'Retry not idempotent');
  check((await reopened.fetch(first.jobId)).version == 2, 'Duplicate revision');
  const second = Mutation(
    operationId: 'synthetic-2',
    jobId: 'FN-1024',
    baseVersion: 1,
    result: 'PASS',
    note: '',
  );
  final obsolete = await reopened.submit(second);
  check(obsolete is Conflict && obsolete.serverJob.version == 2,
      'Stale base accepted');
  await reopened.simulateServerChange(second.jobId);
  final again = await reopened.submit(second.rebase(2));
  check(again is Conflict && again.serverJob.version == 3,
      'Unseen version overwritten');
  final resolved = await reopened.submit(second.rebase(3));
  check(resolved is Accepted && resolved.job.version == 4,
      'Explicit resolution failed');
  final snap =
      Snapshot.initial().copy(online: false, queue: [first], sequence: 1);
  final restored = Snapshot.decode(snap.encode());
  check(
      !restored.online &&
          restored.queue.single.operationId == first.operationId &&
          restored.jobs.length == 4,
      'Queue snapshot did not round-trip');
  print(
      'PASS: durable lost-ack replay, stale base rejection, repeated conflict, explicit rebase, queue JSON round trip.');
}
