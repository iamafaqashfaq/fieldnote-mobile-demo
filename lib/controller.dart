import 'dart:math';

import 'package:flutter/foundation.dart';
import 'api.dart';
import 'model.dart';
import 'store.dart';

class FieldController extends ChangeNotifier {
  FieldController(this.store, this.api);
  final JsonStore store;
  final InspectionApi api;
  Snapshot state = Snapshot.initial();
  bool ready = false, busy = false;
  String message = '';
  String? loadError;
  static const key = 'client-v1';
  static final _random = Random.secure();
  String _newOperationId(int sequence) =>
      'demo-op-$sequence-' +
      List.generate(
              12, (_) => _random.nextInt(256).toRadixString(16).padLeft(2, '0'))
          .join();

  Future<void> initialize() async {
    try {
      final saved = await store.read(key);
      state = saved == null ? Snapshot.initial() : Snapshot.decode(saved);
      ready = true;
    } catch (_) {
      loadError =
          'Local data could not be opened. Close and retry to preserve it.';
    }
    notifyListeners();
  }

  Mutation? pending(String id) {
    for (final op in state.queue) {
      if (op.jobId == id) return op;
    }
    return null;
  }

  Future<void> _save(Snapshot next) async {
    await store.write(key, next.encode());
    state = next;
    notifyListeners();
  }

  Future<void> _run(Future<void> Function() action) async {
    if (busy || !ready) return;
    busy = true;
    message = '';
    notifyListeners();
    try {
      await action();
    } on NetworkFailure {
      message = 'Connection interrupted. Your inspection is safely queued.';
    } catch (_) {
      message = 'Could not save or sync. Previous saved data is preserved.';
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<void> setOnline(bool online) => _run(() async {
        await _save(state.copy(online: online));
        message = online
            ? 'Online simulation enabled. Sync when ready.'
            : 'Offline mode. Inspections will stay on this device.';
      });

  /// A complete checklist is represented by the explicit checks count.
  Future<void> submit(
          String jobId, int completedChecks, String outcome, String note) =>
      _run(() async {
        final job = state.jobs.firstWhere((x) => x.id == jobId);
        if (completedChecks != job.checks.length ||
            !['PASS', 'ISSUE'].contains(outcome) ||
            (outcome == 'ISSUE' && note.trim().isEmpty) ||
            pending(jobId) != null ||
            job.result != null) {
          message = 'Complete every check and add a note for an issue.';
          return;
        }
        final seq = state.sequence + 1;
        final op = Mutation(
            operationId: _newOperationId(seq),
            jobId: jobId,
            baseVersion: job.version,
            result: outcome,
            note: note.trim());
        // Persist first, before making any request.
        await _save(state.copy(queue: [...state.queue, op], sequence: seq));
        if (state.online) {
          await _syncInternal();
        } else {
          message = 'Inspection saved to the offline queue.';
        }
      });
  Future<void> sync() => _run(_syncInternal);
  Future<void> _syncInternal() async {
    if (!state.online) {
      message = 'Go online before syncing.';
      return;
    }
    var count = 0;
    for (final op in List<Mutation>.of(state.queue)) {
      if (op.conflict) continue;
      final response = await api.submit(op);
      if (response is Accepted) {
        await _save(state.copy(
          jobs: [
            for (final job in state.jobs)
              if (job.id == op.jobId) response.job else job
          ],
          queue: state.queue
              .where((x) => x.operationId != op.operationId)
              .toList(),
        ));
        count++;
      } else if (response is Conflict) {
        await _save(state.copy(
          jobs: [
            for (final job in state.jobs)
              if (job.id == op.jobId) response.serverJob else job
          ],
          queue: [
            for (final x in state.queue)
              if (x.operationId == op.operationId) x.blocked() else x
          ],
        ));
      }
    }
    final conflicts = state.queue.where((x) => x.conflict).length;
    message = conflicts > 0
        ? '$count synced · $conflicts need review.'
        : '$count inspection(s) synced.';
  }

  Future<void> resolve(String operationId, {required bool keepLocal}) =>
      _run(() async {
        final op = state.queue.firstWhere((x) => x.operationId == operationId);
        if (!op.conflict || !state.online) {
          message = 'Go online to resolve this conflict.';
          return;
        }
        final server = keepLocal
            ? state.jobs.firstWhere((job) => job.id == op.jobId)
            : await api.fetch(op.jobId);
        final next = [
          for (final x in state.queue)
            if (x.operationId != operationId)
              x
            else if (keepLocal)
              x.rebase(server.version)
        ];
        await _save(state.copy(
          jobs: [
            for (final job in state.jobs)
              if (job.id == op.jobId) server else job
          ],
          queue: next,
        ));
        if (keepLocal) {
          await _syncInternal();
        } else {
          message = 'Server version kept.';
        }
      });
  Future<void> injectConflict(String jobId) => _run(() async {
        await api.simulateServerChange(jobId);
        message = 'Synthetic remote update created. Sync to detect conflict.';
      });
}
