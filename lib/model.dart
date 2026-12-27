import 'dart:convert';

/// Values are synthetic and are never sent to an external service.
class Inspection {
  const Inspection({
    required this.id,
    required this.asset,
    required this.site,
    required this.window,
    required this.checks,
    required this.version,
    this.result,
    this.note = '',
  });
  final String id, asset, site, window;
  final List<String> checks;
  final int version;
  final String? result;
  final String note;
  Inspection completed(String outcome, String details, int revision) =>
      Inspection(
        id: id,
        asset: asset,
        site: site,
        window: window,
        checks: checks,
        version: revision,
        result: outcome,
        note: details,
      );
  Map<String, Object?> toJson() => {
        'id': id,
        'asset': asset,
        'site': site,
        'window': window,
        'checks': checks,
        'version': version,
        'result': result,
        'note': note,
      };
  factory Inspection.fromJson(Map<String, dynamic> j) => Inspection(
        id: j['id'],
        asset: j['asset'],
        site: j['site'],
        window: j['window'],
        checks: List<String>.from(j['checks']),
        version: j['version'],
        result: j['result'],
        note: j['note'] ?? '',
      );
}

class Mutation {
  const Mutation(
      {required this.operationId,
      required this.jobId,
      required this.baseVersion,
      required this.result,
      required this.note,
      this.conflict = false});
  final String operationId, jobId, result, note;
  final int baseVersion;
  final bool conflict;
  Mutation blocked() => Mutation(
      operationId: operationId,
      jobId: jobId,
      baseVersion: baseVersion,
      result: result,
      note: note,
      conflict: true);
  Mutation rebase(int version) => Mutation(
      operationId: operationId,
      jobId: jobId,
      baseVersion: version,
      result: result,
      note: note);
  Map<String, Object?> toJson() => {
        'operationId': operationId,
        'jobId': jobId,
        'baseVersion': baseVersion,
        'result': result,
        'note': note,
        'conflict': conflict
      };
  factory Mutation.fromJson(Map<String, dynamic> j) => Mutation(
        operationId: j['operationId'],
        jobId: j['jobId'],
        baseVersion: j['baseVersion'],
        result: j['result'],
        note: j['note'],
        conflict: j['conflict'] ?? false,
      );
}

const seedInspections = [
  Inspection(
      id: 'FN-1024',
      asset: 'Circulation pump 04',
      site: 'North plant · Utility bay',
      window: '09:00–10:00',
      version: 1,
      checks: [
        'Housing and seals',
        'Operating pressure',
        'Vibration and noise'
      ]),
  Inspection(
      id: 'FN-1025',
      asset: 'Distribution panel 12',
      site: 'Central depot · Bay 2',
      window: '10:30–11:30',
      version: 1,
      checks: ['Enclosure condition', 'Indicator status', 'Access clearance']),
  Inspection(
      id: 'FN-1026',
      asset: 'Air handling unit 07',
      site: 'East campus · Roof level',
      window: '13:00–14:00',
      version: 1,
      checks: ['Filters and vents', 'Fan operation', 'Temperature readings']),
  Inspection(
      id: 'FN-1027',
      asset: 'Loading dock sensor',
      site: 'Central depot · Dock 3',
      window: '14:30–15:30',
      version: 1,
      checks: ['Mounting condition', 'Sensor response', 'Cable routing']),
];

class Snapshot {
  Snapshot(
      {required List<Inspection> jobs,
      required List<Mutation> queue,
      required this.online,
      required this.sequence})
      : jobs = List.unmodifiable(jobs),
        queue = List.unmodifiable(queue);
  final List<Inspection> jobs;
  final List<Mutation> queue;
  final bool online;
  final int sequence;
  factory Snapshot.initial() =>
      Snapshot(jobs: seedInspections, queue: [], online: true, sequence: 0);
  Snapshot copy(
          {List<Inspection>? jobs,
          List<Mutation>? queue,
          bool? online,
          int? sequence}) =>
      Snapshot(
          jobs: jobs ?? this.jobs,
          queue: queue ?? this.queue,
          online: online ?? this.online,
          sequence: sequence ?? this.sequence);
  String encode() => jsonEncode({
        'schema': 1,
        'jobs': jobs.map((x) => x.toJson()).toList(),
        'queue': queue.map((x) => x.toJson()).toList(),
        'online': online,
        'sequence': sequence
      });
  factory Snapshot.decode(String raw) {
    final j = jsonDecode(raw) as Map<String, dynamic>;
    if (j['schema'] != 1) {
      throw const FormatException('Unsupported snapshot schema');
    }
    return Snapshot(
      jobs: (j['jobs'] as List).map((x) => Inspection.fromJson(x)).toList(),
      queue: (j['queue'] as List).map((x) => Mutation.fromJson(x)).toList(),
      online: j['online'],
      sequence: j['sequence'],
    );
  }
}
