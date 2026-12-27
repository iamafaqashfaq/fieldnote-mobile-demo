import 'package:flutter/material.dart';
import 'api.dart';
import 'controller.dart';
import 'model.dart';
import 'store_platform.dart';

const ink = Color(0xff132c3c);
const teal = Color(0xff00786f);
const muted = Color(0xff5a717a);
const paper = Color(0xfff4f7f7);
const amber = Color(0xff975600);
const red = Color(0xffa12432);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = DeviceStore();
  final controller = FieldController(store, DemoInspectionApi(store));
  await controller.initialize();
  runApp(FieldnoteApp(controller: controller));
}

class FieldnoteApp extends StatelessWidget {
  const FieldnoteApp({super.key, required this.controller});
  final FieldController controller;
  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Fieldnote',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(seedColor: teal, primary: teal),
          scaffoldBackgroundColor: paper,
          textTheme: const TextTheme(
              bodyMedium: TextStyle(color: ink),
              bodyLarge: TextStyle(color: ink)),
          appBarTheme: const AppBarTheme(
              backgroundColor: ink,
              foregroundColor: Colors.white,
              elevation: 0,
              scrolledUnderElevation: 0),
          navigationBarTheme: const NavigationBarThemeData(
            backgroundColor: Colors.white,
            indicatorColor: Color(0xffd9efeb),
          ),
          inputDecorationTheme:
              const InputDecorationTheme(border: OutlineInputBorder()),
        ),
        home: Dashboard(controller: controller),
      );
}

class Dashboard extends StatefulWidget {
  const Dashboard({super.key, required this.controller});
  final FieldController controller;
  @override
  State<Dashboard> createState() => _DashboardState();
}

class _DashboardState extends State<Dashboard> {
  int tab = 0;
  FieldController get c => widget.controller;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
      listenable: c,
      builder: (context, _) {
        if (!c.ready) {
          return Scaffold(
              body: Center(
                  child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(c.loadError ?? 'Loading local workspace…'))));
        }
        final pending = c.state.queue.length;
        return Scaffold(
          appBar: AppBar(
            toolbarHeight: 68,
            title: Row(children: [
              Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                      color: const Color(0xff42c7b6),
                      borderRadius: BorderRadius.circular(11)),
                  child: const Icon(Icons.fact_check_outlined,
                      size: 23, color: ink)),
              const SizedBox(width: 10),
              Flexible(
                  child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: const Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('fieldnote',
                                style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -.5,
                                    fontSize: 23)),
                            Text('FIELD OPERATIONS',
                                style: TextStyle(
                                    letterSpacing: 1.5,
                                    fontSize: 9,
                                    color: Color(0xffc4d5d9))),
                          ]))),
            ]),
            actions: [
              Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: TextButton.icon(
                    key: const Key('connection'),
                    onPressed:
                        c.busy ? null : () => c.setOnline(!c.state.online),
                    icon: Icon(c.state.online ? Icons.wifi : Icons.wifi_off,
                        size: 17, color: Colors.white),
                    label: Text(c.state.online ? 'Online' : 'Offline',
                        style: const TextStyle(
                            color: Colors.white, fontWeight: FontWeight.w600)),
                  ))
            ],
          ),
          body: SafeArea(
              top: false,
              child: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 640),
                    child: Column(children: [
                      if (c.busy) const LinearProgressIndicator(minHeight: 3),
                      if (c.message.isNotEmpty)
                        Container(
                          margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                              color: const Color(0xffe3f1ed),
                              borderRadius: BorderRadius.circular(10)),
                          child: Row(children: [
                            const Icon(Icons.info_outline,
                                color: teal, size: 18),
                            const SizedBox(width: 8),
                            Expanded(
                                child: Text(c.message,
                                    style: const TextStyle(fontSize: 13)))
                          ]),
                        ),
                      Expanded(
                          child: switch (tab) {
                        1 => _queue(),
                        2 => _about(),
                        _ => _work()
                      }),
                    ])),
              )),
          bottomNavigationBar: NavigationBar(
              selectedIndex: tab,
              onDestinationSelected: (value) => setState(() => tab = value),
              destinations: [
                const NavigationDestination(
                    icon: Icon(Icons.assignment_outlined),
                    selectedIcon: Icon(Icons.assignment),
                    label: 'Work'),
                NavigationDestination(
                    icon: Badge(
                        label: Text('$pending'),
                        isLabelVisible: pending > 0,
                        child: const Icon(Icons.sync_outlined)),
                    label: 'Sync queue'),
                const NavigationDestination(
                    icon: Icon(Icons.settings_outlined),
                    selectedIcon: Icon(Icons.settings),
                    label: 'Demo'),
              ]),
        );
      });

  Widget _work() {
    final jobs = c.state.jobs;
    final done =
        jobs.where((x) => x.result != null && c.pending(x.id) == null).length;
    final count = c.state.queue.length;
    final open = jobs.length - done - count;
    return ListView(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
        children: [
          const Text('YOUR WORKSPACE',
              style: TextStyle(
                  color: muted,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.7)),
          const SizedBox(height: 5),
          const Text('Today’s inspections',
              style: TextStyle(
                  color: ink,
                  fontSize: 27,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -.7)),
          const SizedBox(height: 6),
          Text('Synthetic shift · ${jobs.length} assigned inspections',
              style: const TextStyle(color: muted)),
          const SizedBox(height: 18),
          Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 17),
              decoration: BoxDecoration(
                  color: ink, borderRadius: BorderRadius.circular(18)),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('SHIFT PROGRESS',
                        style: TextStyle(
                            color: Color(0xffabc5cb),
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.5)),
                    const SizedBox(height: 13),
                    Row(children: [
                      _metric('$open', 'Open'),
                      _metric('$count', 'Queued'),
                      _metric('$done', 'Synced')
                    ]),
                    const SizedBox(height: 14),
                    ClipRRect(
                        borderRadius: BorderRadius.circular(5),
                        child: LinearProgressIndicator(
                            value: jobs.isEmpty ? 0 : done / jobs.length,
                            minHeight: 7,
                            color: const Color(0xff42c7b6),
                            backgroundColor: const Color(0xff3a5360))),
                  ])),
          const SizedBox(height: 22),
          const Text('Assigned work',
              style: TextStyle(
                  color: ink, fontSize: 19, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          for (final job in jobs) _jobCard(job),
        ]);
  }

  Widget _metric(String value, String label) => Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(value,
            style: const TextStyle(
                color: Colors.white,
                fontSize: 30,
                fontWeight: FontWeight.w700)),
        Text(label,
            style: const TextStyle(color: Color(0xffd0dfe2), fontSize: 12)),
      ]));
  Widget _jobCard(Inspection job) {
    final op = c.pending(job.id);
    final status = op?.conflict == true
        ? 'Review needed'
        : op != null
            ? 'Queued'
            : job.result != null
                ? 'Synced'
                : 'Open';
    final color = op?.conflict == true
        ? red
        : op != null
            ? amber
            : job.result != null
                ? teal
                : muted;
    final icon = job.id == 'FN-1024'
        ? Icons.water_drop_outlined
        : job.id == 'FN-1025'
            ? Icons.electrical_services
            : job.id == 'FN-1026'
                ? Icons.air
                : Icons.sensors;
    return Card(
        margin: const EdgeInsets.only(bottom: 10),
        color: Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: const BorderSide(color: Color(0xffdde5e5))),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () {
            if (op != null) {
              setState(() => tab = 1);
            } else {
              Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => InspectionPage(job: job, controller: c)));
            }
          },
          child: Padding(
              padding: const EdgeInsets.all(14),
              child:
                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                        color: const Color(0xffe4f2ef),
                        borderRadius: BorderRadius.circular(12)),
                    child: Icon(icon, color: teal, size: 23)),
                const SizedBox(width: 12),
                Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                      Text(job.asset,
                          style: const TextStyle(
                              color: ink,
                              fontWeight: FontWeight.w700,
                              fontSize: 16)),
                      const SizedBox(height: 4),
                      Text(job.site,
                          style: const TextStyle(color: muted, fontSize: 12)),
                      const SizedBox(height: 8),
                      Wrap(spacing: 7, runSpacing: 5, children: [
                        Text(job.id,
                            style: const TextStyle(
                                color: muted,
                                fontSize: 11,
                                fontWeight: FontWeight.w600)),
                        Text(job.window,
                            style: const TextStyle(color: muted, fontSize: 11)),
                        _pill(status, color),
                      ]),
                    ])),
                const Icon(Icons.chevron_right, color: muted, size: 20),
              ])),
        ));
  }

  Widget _queue() =>
      ListView(padding: const EdgeInsets.fromLTRB(16, 20, 16, 24), children: [
        const Text('LOCAL-FIRST SYNC',
            style: TextStyle(
                fontSize: 11,
                color: muted,
                letterSpacing: 1.6,
                fontWeight: FontWeight.w700)),
        const SizedBox(height: 5),
        const Text('Sync queue',
            style: TextStyle(
                fontSize: 28, color: ink, fontWeight: FontWeight.w800)),
        const SizedBox(height: 6),
        const Text(
            'Saved locally before sending. Retry without creating duplicate inspections.',
            style: TextStyle(color: muted)),
        const SizedBox(height: 18),
        FilledButton.icon(
            key: const Key('syncNow'),
            onPressed: c.busy || !c.state.online || c.state.queue.isEmpty
                ? null
                : c.sync,
            icon: const Icon(Icons.sync),
            label: const Text('Sync now')),
        if (!c.state.online)
          const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text(
                  'Offline simulation active. Your queue stays on this device.',
                  style: TextStyle(color: amber))),
        const SizedBox(height: 18),
        if (c.state.queue.isEmpty)
          Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                  color: Colors.white, borderRadius: BorderRadius.circular(16)),
              child: const Column(children: [
                Icon(Icons.cloud_done_outlined, color: teal, size: 42),
                SizedBox(height: 12),
                Text('All caught up',
                    style:
                        TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                SizedBox(height: 4),
                Text('No pending inspections', style: TextStyle(color: muted)),
              ])),
        for (final op in c.state.queue) _queueCard(op),
      ]);
  Widget _queueCard(Mutation op) {
    final job = c.state.jobs.firstWhere((x) => x.id == op.jobId);
    return Card(
        color: Colors.white,
        elevation: 0,
        margin: const EdgeInsets.only(bottom: 12),
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side:
                BorderSide(color: op.conflict ? red : const Color(0xffdde5e5))),
        child: Padding(
            padding: const EdgeInsets.all(15),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(
                    child: Text(job.asset,
                        style: const TextStyle(
                            fontWeight: FontWeight.w700, fontSize: 16))),
                _pill(op.conflict ? 'Conflict' : 'Queued',
                    op.conflict ? red : amber)
              ]),
              const SizedBox(height: 7),
              Text('${op.jobId} · ${op.operationId} · base v${op.baseVersion}',
                  style: const TextStyle(color: muted, fontSize: 12)),
              const SizedBox(height: 6),
              Text('Your result: ${op.result}',
                  style: const TextStyle(fontWeight: FontWeight.w600)),
              if (op.note.isNotEmpty) Text(op.note),
              if (op.conflict) ...[
                const Divider(height: 24),
                Text('Remote revision v${job.version}: ${job.result ?? "Open"}',
                    style: const TextStyle(
                        fontWeight: FontWeight.w600, color: red)),
                Text(job.note, style: const TextStyle(color: muted)),
                const SizedBox(height: 8),
                const Text(
                    'Review the two versions. Your result is not overwritten automatically.'),
                const SizedBox(height: 10),
                FilledButton.tonal(
                    onPressed: c.busy || !c.state.online
                        ? null
                        : () => c.resolve(op.operationId, keepLocal: true),
                    child: const Text('Keep my inspection')),
                OutlinedButton(
                    onPressed: c.busy || !c.state.online
                        ? null
                        : () => c.resolve(op.operationId, keepLocal: false),
                    child: const Text('Use server version')),
              ] else ...[
                const SizedBox(height: 6),
                OutlinedButton.icon(
                    onPressed: c.busy ? null : () => c.injectConflict(op.jobId),
                    icon: const Icon(Icons.science_outlined, size: 17),
                    label: const Text('Simulate remote change')),
              ],
            ])));
  }

  Widget _about() =>
      ListView(padding: const EdgeInsets.fromLTRB(16, 20, 16, 24), children: [
        const Text('DEMO CONTROLS',
            style: TextStyle(
                color: muted,
                letterSpacing: 1.5,
                fontWeight: FontWeight.bold,
                fontSize: 11)),
        const SizedBox(height: 5),
        const Text('Reliability lab',
            style: TextStyle(
                color: ink, fontSize: 28, fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        const Text(
            'Exercise real client-side persistence with a simulated local API, no external service.'),
        const SizedBox(height: 16),
        Card(
            color: Colors.white,
            elevation: 0,
            child: SwitchListTile(
                title: const Text('Simulated connectivity'),
                subtitle: Text(c.state.online ? 'Online' : 'Offline'),
                value: c.state.online,
                onChanged: c.busy ? null : c.setOnline)),
        if (c.api is DemoInspectionApi)
          Card(
              color: Colors.white,
              elevation: 0,
              child: ListTile(
                leading: const Icon(Icons.power_settings_new, color: amber),
                title: const Text('Interrupt next sync'),
                subtitle: const Text('Reject next request before applying it'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  (c.api as DemoInspectionApi).failNext = true;
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                      content: Text('Next sync will fail safely.')));
                },
              )),
        const SizedBox(height: 16),
        Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
                color: const Color(0xffe4f2ef),
                borderRadius: BorderRadius.circular(14)),
            child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('About Fieldnote',
                      style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: ink,
                          fontSize: 18)),
                  SizedBox(height: 8),
                  Text(
                      'AI-assisted synthetic portfolio demonstration, not an employer application. All assets, inspections and remote changes are fictional. The server is a simulation running on this device; connectivity is deliberately controllable.'),
                ])),
      ]);
}

Widget _pill(String label, Color color) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
        color: color.withValues(alpha: .10),
        borderRadius: BorderRadius.circular(10)),
    child: Text(label,
        style: TextStyle(
            color: color, fontSize: 11, fontWeight: FontWeight.w700)));

class InspectionPage extends StatefulWidget {
  const InspectionPage(
      {super.key, required this.job, required this.controller});
  final Inspection job;
  final FieldController controller;
  @override
  State<InspectionPage> createState() => _InspectionPageState();
}

class _InspectionPageState extends State<InspectionPage> {
  final checked = <int>{};
  final note = TextEditingController();
  String outcome = 'PASS';
  bool submitting = false;
  @override
  void dispose() {
    note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final job = widget.job;
    final locked = job.result != null;
    final valid = !submitting &&
        checked.length == job.checks.length &&
        (outcome != 'ISSUE' || note.text.trim().isNotEmpty);
    return Scaffold(
      appBar:
          AppBar(title: const Text('Inspection detail'), centerTitle: false),
      body: SafeArea(
          child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: ListView(
                    key: const Key('inspectionList'),
                    padding: const EdgeInsets.all(16),
                    children: [
                      Text(job.id,
                          style: const TextStyle(
                              color: muted,
                              letterSpacing: 1.4,
                              fontSize: 12,
                              fontWeight: FontWeight.bold)),
                      const SizedBox(height: 5),
                      Text(job.asset,
                          style: const TextStyle(
                              fontSize: 26,
                              fontWeight: FontWeight.w800,
                              color: ink)),
                      const SizedBox(height: 5),
                      Text(job.site, style: const TextStyle(color: muted)),
                      const SizedBox(height: 6),
                      Text('Scheduled ${job.window} · Revision v${job.version}',
                          style: const TextStyle(color: muted, fontSize: 12)),
                      const SizedBox(height: 18),
                      if (locked)
                        Container(
                            padding: const EdgeInsets.all(18),
                            decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(14)),
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _pill('Synced', teal),
                                  const SizedBox(height: 10),
                                  Text('Result: ${job.result}',
                                      style: const TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.bold)),
                                  if (job.note.isNotEmpty) Text(job.note),
                                ]))
                      else ...[
                        const Text('CHECKLIST',
                            style: TextStyle(
                                color: muted,
                                fontSize: 11,
                                letterSpacing: 1.4,
                                fontWeight: FontWeight.bold)),
                        const SizedBox(height: 8),
                        for (var i = 0; i < job.checks.length; i++)
                          Card(
                              color: Colors.white,
                              elevation: 0,
                              child: CheckboxListTile(
                                key: Key('check$i'),
                                activeColor: teal,
                                title: Text(job.checks[i]),
                                subtitle: const Text('Confirm visually'),
                                value: checked.contains(i),
                                onChanged: submitting
                                    ? null
                                    : (value) => setState(() {
                                          if (value == true) {
                                            checked.add(i);
                                          } else {
                                            checked.remove(i);
                                          }
                                        }),
                              )),
                        const SizedBox(height: 18),
                        const Text('OUTCOME',
                            style: TextStyle(
                                color: muted,
                                fontSize: 11,
                                letterSpacing: 1.4,
                                fontWeight: FontWeight.bold)),
                        const SizedBox(height: 8),
                        SegmentedButton<String>(
                            segments: const [
                              ButtonSegment(
                                  value: 'PASS',
                                  label: Text('Pass'),
                                  icon: Icon(Icons.check_circle_outline)),
                              ButtonSegment(
                                  value: 'ISSUE',
                                  label: Text('Issue found'),
                                  icon: Icon(Icons.warning_amber)),
                            ],
                            selected: {
                              outcome
                            },
                            onSelectionChanged: submitting
                                ? null
                                : (value) =>
                                    setState(() => outcome = value.first)),
                        const SizedBox(height: 16),
                        TextField(
                            key: const Key('note'),
                            controller: note,
                            minLines: 3,
                            maxLines: 4,
                            maxLength: 300,
                            enabled: !submitting,
                            onChanged: (_) => setState(() {}),
                            decoration: InputDecoration(
                                labelText: outcome == 'ISSUE'
                                    ? 'Issue details (required)'
                                    : 'Add notes (optional)',
                                alignLabelWithHint: true,
                                fillColor: Colors.white,
                                filled: true)),
                        const SizedBox(height: 8),
                        Text(
                            widget.controller.state.online
                                ? 'Your result is saved locally before sync.'
                                : 'Offline. Your result will be queued locally.',
                            style: const TextStyle(color: muted, fontSize: 12)),
                        const SizedBox(height: 12),
                        FilledButton.icon(
                            key: const Key('saveInspection'),
                            onPressed: !valid
                                ? null
                                : () async {
                                    setState(() => submitting = true);
                                    await widget.controller.submit(job.id,
                                        checked.length, outcome, note.text);
                                    if (!context.mounted) return;
                                    if (widget.controller.pending(job.id) !=
                                            null ||
                                        widget.controller.state.jobs
                                                .firstWhere(
                                                    (x) => x.id == job.id)
                                                .result !=
                                            null) {
                                      Navigator.of(context).pop();
                                    } else {
                                      setState(() => submitting = false);
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(SnackBar(
                                              content: Text(
                                                  widget.controller.message)));
                                    }
                                  },
                            icon: const Icon(Icons.save_outlined),
                            label: Text(
                                submitting ? 'Saving…' : 'Save inspection')),
                      ],
                    ]),
              ))),
    );
  }
}
