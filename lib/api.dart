import 'dart:convert';
import 'model.dart';
import 'store.dart';

sealed class SyncReply {}

class Accepted extends SyncReply {
  Accepted(this.job);
  final Inspection job;
}

class Conflict extends SyncReply {
  Conflict(this.serverJob);
  final Inspection serverJob;
}

class NetworkFailure implements Exception {
  const NetworkFailure();
}

/// Replacing this interface with HTTP is intentionally outside the demo's scope.
abstract interface class InspectionApi {
  Future<SyncReply> submit(Mutation mutation);
  Future<Inspection> fetch(String jobId);
  Future<void> simulateServerChange(String jobId);
}

/// A durable, in-process fake server. Its separate record includes receipt IDs
/// so a lost acknowledgement cannot apply the same mutation twice.
class DemoInspectionApi implements InspectionApi {
  DemoInspectionApi(this.store);
  final JsonStore store;
  bool failNext = false;
  bool loseNextAck = false;
  static const key = 'server-v1';
  Future<Map<String, dynamic>> _load() async {
    final raw = await store.read(key);
    return raw == null
        ? {
            'jobs': {for (final j in seedInspections) j.id: j.toJson()},
            'receipts': <String, dynamic>{},
          }
        : jsonDecode(raw) as Map<String, dynamic>;
  }

  @override
  Future<SyncReply> submit(Mutation mutation) async {
    if (failNext) {
      failNext = false;
      throw const NetworkFailure();
    }
    final state = await _load();
    final jobs = state['jobs'] as Map<String, dynamic>;
    final receipts = state['receipts'] as Map<String, dynamic>;
    if (receipts.containsKey(mutation.operationId)) {
      return Accepted(Inspection.fromJson(receipts[mutation.operationId]));
    }
    final job = Inspection.fromJson(jobs[mutation.jobId]);
    if (job.version != mutation.baseVersion) return Conflict(job);
    final updated =
        job.completed(mutation.result, mutation.note, job.version + 1);
    jobs[job.id] = updated.toJson();
    receipts[mutation.operationId] = updated.toJson();
    await store.write(key, jsonEncode(state));
    if (loseNextAck) {
      loseNextAck = false;
      throw const NetworkFailure();
    }
    return Accepted(updated);
  }

  @override
  Future<Inspection> fetch(String jobId) async {
    final state = await _load();
    return Inspection.fromJson(state['jobs'][jobId]);
  }

  @override
  Future<void> simulateServerChange(String jobId) async {
    final state = await _load();
    final current = Inspection.fromJson(state['jobs'][jobId]);
    state['jobs'][jobId] = current
        .completed('PASS', 'Synthetic remote inspection', current.version + 1)
        .toJson();
    await store.write(key, jsonEncode(state));
  }
}
