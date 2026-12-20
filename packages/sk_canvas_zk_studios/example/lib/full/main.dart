import 'dart:async';
import 'dart:convert';

import 'package:sk_canvas_zk_studios/sk_canvas_zk_studios.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'assets.dart';
import 'team.dart';
import 'package:sk_canvas_zk_studios/studio.dart';
import 'dart:math' as math;
part 'tools.dart';
part 'collaboration.dart';

const accent = Color(0xff5443c6);
const line = Color(0xffe1e2ec);
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final sample = await rootBundle.loadString('assets/sample.json');
  SKCanvasProject project;
  try {
    project = SKCanvasProject.decode(
      prefs.getString('local-project') ?? sample,
    );
  } catch (_) {
    project = SKCanvasProject.decode(sample);
  }
  runApp(SKCanvasZKStudios(initial: project, prefs: prefs, welcome: true));
}

class SKCanvasZKStudios extends StatelessWidget {
  final SKCanvasProject initial;
  final SharedPreferences prefs;
  final bool welcome;
  const SKCanvasZKStudios({
    this.welcome = false,
    super.key,
    required this.initial,
    required this.prefs,
  });
  @override
  Widget build(BuildContext context) => MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'SK_canvas_ZK_studios',
        theme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(seedColor: accent),
          scaffoldBackgroundColor: Colors.white,
          inputDecorationTheme: const InputDecorationTheme(
            isDense: true,
            filled: true,
            fillColor: Color(0xfff5f5fb),
            border: OutlineInputBorder(borderSide: BorderSide.none),
            contentPadding: EdgeInsets.symmetric(horizontal: 11, vertical: 13),
          ),
        ),
        home: _Studio(initial, prefs, welcome),
      );
}

class _Studio extends StatefulWidget {
  final SKCanvasProject initial;
  final SharedPreferences prefs;
  final bool welcome;
  const _Studio(this.initial, this.prefs, this.welcome);
  @override
  State<_Studio> createState() => _StudioState();
}

class _StudioState extends State<_Studio> {
  late SKCanvasProject p;
  int selected = 0, epoch = 0;
  final undo = <SKCanvasProject>[], redo = <SKCanvasProject>[];
  bool preview = false, dirty = false, syncing = false, conflict = false;
  double zoom = 1;
  Team team = Team();
  SKCanvasProject? personal, base;
  SKCanvasMap? style;
  List peers = [];
  Offset? pointer;
  Timer? storeTimer, poll;
  String status = 'Local draft';
  SharedPreferences get prefs => widget.prefs;
  final scaffold = GlobalKey<ScaffoldState>();
  bool get readOnly => team.role == 'viewer' || conflict;
  SKCanvasMap? get current =>
      selected >= 0 && selected < p.layers.length ? p.layers[selected] : null;
  @override
  void initState() {
    super.initState();
    p = widget.initial;
    if (widget.welcome)
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) guarded(() => newScreen(start: true));
      });
    poll = Timer.periodic(const Duration(milliseconds: 600), (_) => sync());
  }

  @override
  void dispose() {
    poll?.cancel();
    storeTimer?.cancel();
    team.connection.close();
    super.dispose();
  }

  void refresh(VoidCallback action) {
    if (mounted) setState(action);
  }

  void note(Object text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text.toString())));
  }

  Future<void> guarded(FutureOr<void> Function() job) async {
    try {
      await job();
    } catch (e) {
      note(e);
    }
  }

  void changed() {
    if (team.joined) {
      dirty = true;
      status = 'Saving…';
      return;
    }
    storeTimer?.cancel();
    final project = p;
    storeTimer = Timer(
      const Duration(milliseconds: 250),
      () => guarded(() async {
        if (!await widget.prefs.setString('local-project', project.encode()))
          note('Storage full. Export JSON.');
      }),
    );
  }

  void commit(SKCanvasProject next, {int? focus}) {
    if (readOnly) {
      note('Read only. Check Team for details.');
      return;
    }
    try {
      final checked = next.copy();
      if (utf8.encode(checked.encode()).length > 18000000)
        throw const FormatException('Project too large. Remove large assets.');
      setState(() {
        undo.add(p);
        if (undo.length > 50) undo.removeAt(0);
        redo.clear();
        p = checked;
        selected = focus ?? selected;
        epoch++;
        preview = false;
        changed();
      });
    } catch (e) {
      note(e);
    }
  }

  void edit(void Function(SKCanvasMap) fn) {
    if (current == null) return;
    final next = p.copy();
    fn(next.layers[selected]);
    commit(next);
  }

  void history(List<SKCanvasProject> from, List<SKCanvasProject> to) {
    if (from.isEmpty || readOnly) return;
    setState(() {
      to.add(p);
      p = from.removeLast();
      selected = p.layers.length - 1;
      preview = false;
      epoch++;
      changed();
    });
  }

  Future<void> newScreen({bool start = false}) async {
    if (readOnly || team.joined) {
      note('Leave the shared canvas before starting a new design.');
      return;
    }
    final next = await chooseScreen(context,
        resume: start
            ? (prefs.containsKey('local-project')
                ? 'Resume ${p.name}'
                : 'Try the Study room sample')
            : null);
    if (!mounted || next == null) return;
    if (prefs.containsKey('local-project')) {
      await prefs.setString('previous-project', p.encode());
      if (!mounted) return;
    }
    commit(next, focus: -1);
    setState(() => zoom = 1);
  }

  void add(String kind, {Offset? at, String? text}) {
    final q = p.copy(), shift = 12 * (p.layers.length % 6);
    q.layers.add(
      skLayer(
        kind,
        text: text,
        x: at?.dx.round() ?? 20 + shift,
        y: at?.dy.round() ?? 20 + shift,
      ),
    );
    commit(q, focus: q.layers.length - 1);
  }

  void move(int n) {
    final at = selected + n;
    if (at < 0 || at >= p.layers.length) return;
    final q = p.copy();
    q.layers.insert(at, q.layers.removeAt(selected));
    commit(q, focus: at);
  }

  void choose(int i) {
    if (selected != i || preview)
      setState(() {
        selected = i;
        preview = false;
        epoch++;
      });
  }

  Widget icon(IconData data, String label, VoidCallback? tap) =>
      IconButton(tooltip: label, onPressed: tap, icon: Icon(data, size: 20));
  Widget title(String s) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Text(
          s,
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
        ),
      );
  Widget pair(Widget a, Widget b) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Row(
          children: [
            Expanded(child: a),
            const SizedBox(width: 8),
            Expanded(child: b),
          ],
        ),
      );
  Widget field(
    String label,
    dynamic initial,
    ValueChanged<String> change, {
    bool number = false,
  }) {
    return TextFormField(
      key: ValueKey('$epoch:$label:$initial'),
      initialValue: '$initial',
      readOnly: readOnly,
      keyboardType: number
          ? const TextInputType.numberWithOptions(signed: true)
          : TextInputType.text,
      decoration: InputDecoration(labelText: label),
      onFieldSubmitted: change,
      onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
    );
  }

  Widget selector(String key, String label, List<String> items) {
    final b = current!;
    return DropdownButtonFormField<String>(
      key: ValueKey('$epoch-$key'),
      value: items.contains(b[key]) ? b[key] : null,
      isExpanded: true,
      decoration: InputDecoration(labelText: label),
      items: items
          .map(
            (v) => DropdownMenuItem(
              value: v,
              child: Text(v, overflow: TextOverflow.ellipsis),
            ),
          )
          .toList(),
      onChanged: readOnly
          ? null
          : (v) => edit((a) {
                a[key] = v;
                if (key == 'icon') a.remove('iconId');
                if (key == 'shape' && v == 'Circle') a['h'] = a['w'];
                if (key == 'shape' && v != 'Box' && a['look'] == 'Text') {
                  a['look'] = 'Solid';
                  if (a['fill'] == '#ffffff') a['fill'] = '#eeebff';
                }
              }),
    );
  }

  Widget inspector() {
    final b = current;
    Widget property(String key, String label, {bool numeric = false}) =>
        field(label, b![key] ?? '', (s) {
          if (numeric && int.tryParse(s) == null) {
            note('Enter a whole number.');
            return;
          }
          edit((a) {
            a[key] = numeric ? int.parse(s) : s;
            if (a['shape'] == 'Circle') {
              if (key == 'h') {
                a['w'] = a['h'];
              } else {
                a['h'] = a['w'];
              }
            }
          });
        }, number: numeric);
    Widget dimension(String key) =>
        field(key == 'width' ? 'Width' : 'Height', p.data[key], (v) {
          final q = p.copy();
          q.data[key] = int.tryParse(v);
          commit(q);
        }, number: true);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
      children: [
        title('Canvas'),
        field('Project name', p.name, (s) {
          final q = p.copy();
          q.data['name'] = s;
          commit(q);
        }),
        const SizedBox(height: 10),
        pair(dimension('width'), dimension('height')),
        SKColorField('Canvas color', p.background, (v) {
          final next = p.copy();
          next.data['background'] = v;
          commit(next);
        }),
        const Divider(),
        if (b == null)
          const Text('Pick a layer to edit it.')
        else ...[
          title('${b["type"]} settings'),
          const Text(
            'Press Enter or Done to apply typed values.',
            style: TextStyle(fontSize: 12, color: Colors.blueGrey),
          ),
          const SizedBox(height: 12),
          property('text', 'Label or placeholder'),
          if (b['type'] == 'Button') ...[
            const SizedBox(height: 10),
            property('message', 'Message on tap'),
          ],
          const SizedBox(height: 12),
          pair(
            property('x', 'X', numeric: true),
            property('y', 'Y', numeric: true),
          ),
          pair(
            property('w', 'Layer width', numeric: true),
            property('h', 'Layer height', numeric: true),
          ),
          pair(
            selector('shape', 'Shape', [
              'Box',
              'Rounded',
              'Pill',
              'Circle',
              'Oval',
              ...skCanvasPaths.keys,
              'Custom',
            ]),
            selector('look', 'Style', [
              'Solid',
              'Text',
              'Tinted',
              'Outline',
              'Raised',
            ]),
          ),
          if (b['shape'] == 'Custom') property('points', 'X,Y pairs in %'),
          pair(
            property('radius', 'Radius', numeric: true),
            property('font', 'Font px', numeric: true),
          ),
          pair(
              SKColorField(
                  'Fill',
                  b['fill'],
                  (v) => edit((a) {
                        a['fill'] = v;
                        if (a['look'] == 'Text') a['look'] = 'Solid';
                      })),
              SKColorField('Text', b['ink'], (v) => edit((a) => a['ink'] = v))),
          pair(
            selector('align', 'Align', ['left', 'center', 'right']),
            selector('icon', 'Icon', skCanvasIcons.keys.toList()),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Icon only'),
            value: b['only'],
            onChanged: readOnly ? null : (v) => edit((a) => a['only'] = v),
          ),
          Wrap(
            children: [
              icon(Icons.flip_to_back, 'Send back', () => move(-1)),
              icon(Icons.flip_to_front, 'Bring forward', () => move(1)),
              icon(Icons.copy, 'Duplicate', () {
                final q = p.copy(), a = Map<String, dynamic>.from(b);
                a['id'] = skLayerId();
                a['x'] += 14;
                a['y'] += 14;
                q.layers.add(a);
                commit(q, focus: q.layers.length - 1);
              }),
              icon(Icons.delete_outline, 'Remove', () {
                final q = p.copy();
                q.layers.removeAt(selected);
                commit(q, focus: q.layers.length - 1);
              }),
            ],
          ),
          OutlinedButton(
            onPressed: () => guarded(assetsPanel),
            child: const Text('Fonts & icons'),
          ),
          OutlinedButton(
            onPressed: () => guarded(
              () => saveText('layer.bcomponent', jsonEncode(component(p, b))),
            ),
            child: const Text('Save component'),
          ),
        ],
      ],
    );
  }

  Widget palette() {
    const icons = [
      Icons.smart_button,
      Icons.title,
      Icons.text_fields,
      Icons.crop_landscape,
      Icons.input,
      Icons.category_outlined,
      Icons.height,
    ];
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        OutlinedButton.icon(
          onPressed:
              readOnly || team.joined ? null : () => guarded(() => newScreen()),
          icon: const Icon(Icons.dashboard_customize_outlined),
          label: const Text('Samples'),
        ),
        title('Insert'),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (int i = 0; i < skCanvasTypes.length; i++)
              Draggable<String>(
                data: skCanvasTypes[i],
                feedback: Material(
                  color: Colors.transparent,
                  child: Chip(label: Text(skCanvasTypes[i])),
                ),
                child: SizedBox(
                  width: 86,
                  height: 62,
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      padding: EdgeInsets.zero,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    onPressed: readOnly ? null : () => add(skCanvasTypes[i]),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [Icon(icons[i]), Text(skCanvasTypes[i])],
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 14),
        TextField(
          enabled: !readOnly,
          decoration: const InputDecoration(
            hintText: 'Add button Save',
            prefixIcon: Icon(Icons.bolt_outlined),
          ),
          onSubmitted: (text) {
            final match = RegExp(
              r'^add (\w+)(?: (.*))?$',
              caseSensitive: false,
            ).firstMatch(text.trim());
            for (final t in skCanvasTypes) {
              if (t.toLowerCase() == match?.group(1)?.toLowerCase()) {
                add(t, text: match?.group(2));
                return;
              }
            }
            note('Try Add button Save');
          },
        ),
        title('Layers · ${p.layers.length}'),
        for (int i = p.layers.length - 1; i >= 0; i--)
          ListTile(
            dense: true,
            selected: selected == i,
            selectedTileColor: const Color(0xffefedff),
            contentPadding: const EdgeInsets.symmetric(horizontal: 8),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
            leading: Icon(
              icons[skCanvasTypes.indexOf(p.layers[i]['type'])],
              size: 17,
            ),
            title: Text(
              p.layers[i]['text'] == ''
                  ? p.layers[i]['type']
                  : p.layers[i]['text'],
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            onTap: () => choose(i),
          ),
      ],
    );
  }

  final boardKey = GlobalKey();
  Widget board() {
    return DragTarget<String>(
      onWillAcceptWithDetails: (_) => !preview && !readOnly,
      onAcceptWithDetails: (details) {
        final box = boardKey.currentContext!.findRenderObject() as RenderBox;
        add(details.data, at: box.globalToLocal(details.offset));
      },
      builder: (context, _, __) => MouseRegion(
        key: boardKey,
        onHover: (e) => pointer = e.localPosition,
        onExit: (_) => pointer = null,
        child: Stack(
          children: [
            if (preview || readOnly)
              SKCanvas(project: p)
            else
              SKCanvasEditor(
                project: p,
                selected: selected,
                onSelect: choose,
                onChanged: (next) => commit(next),
              ),
            if (!preview)
              for (final peer in peers)
                if (peer['x'] != null && peer['y'] != null)
                  Positioned(
                    left: (peer['x'] as num).toDouble(),
                    top: (peer['y'] as num).toDouble(),
                    child: IgnorePointer(
                      child: ColoredBox(
                        color: Colors.teal,
                        child: Text(
                          ' ↖ ${peer["user"]} ',
                          style: const TextStyle(color: Colors.white),
                        ),
                      ),
                    ),
                  ),
          ],
        ),
      ),
    );
  }

  Widget workspace(bool narrow) => ColoredBox(
        color: const Color(0xffeff0f7),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(8),
              child: Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (narrow)
                    icon(
                      Icons.add_box_outlined,
                      'Insert & layers',
                      () => scaffold.currentState?.openDrawer(),
                    ),
                  ChoiceChip(
                    label: const Text('Design'),
                    selected: !preview,
                    onSelected: (_) => setState(() => preview = false),
                  ),
                  const SizedBox(width: 6),
                  ChoiceChip(
                    label: const Text('Preview'),
                    selected: preview,
                    onSelected: (_) => setState(() => preview = true),
                  ),
                  icon(
                    Icons.remove,
                    'Zoom out',
                    () => setState(
                      () => zoom = (zoom - .15).clamp(.25, 3).toDouble(),
                    ),
                  ),
                  Text('${(zoom * 100).round()}%'),
                  icon(
                    Icons.add,
                    'Zoom in',
                    () => setState(
                      () => zoom = (zoom + .15).clamp(.25, 3).toDouble(),
                    ),
                  ),
                  if (narrow)
                    icon(
                      Icons.tune,
                      'Properties',
                      () => scaffold.currentState?.openEndDrawer(),
                    ),
                ],
              ),
            ),
            Expanded(
              child: LayoutBuilder(
                builder: (context, c) {
                  final scale = zoom *
                      math.min(
                          1.0,
                          math.min(math.max(1.0, c.maxWidth - 30) / p.width,
                              math.max(1.0, c.maxHeight - 30) / p.height));
                  return SingleChildScrollView(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          minWidth: c.maxWidth,
                          minHeight: c.maxHeight,
                        ),
                        child: Center(
                          child: Padding(
                            padding: const EdgeInsets.all(15),
                            child: DecoratedBox(
                              decoration: const BoxDecoration(
                                boxShadow: [
                                  BoxShadow(
                                      color: Color(0x23191743), blurRadius: 20),
                                ],
                              ),
                              child: SizedBox(
                                width: p.width * scale,
                                height: p.height * scale,
                                child: FittedBox(child: board()),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(10),
              child: Text(
                '$status   •   ${p.width.toInt()} × ${p.height.toInt()}   •   ${p.name}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      );
  @override
  Widget build(BuildContext context) {
    final narrow = MediaQuery.sizeOf(context).width < 980;
    return Scaffold(
      key: scaffold,
      drawer: narrow ? Drawer(child: SafeArea(child: palette())) : null,
      endDrawer: narrow ? Drawer(child: SafeArea(child: inspector())) : null,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                children: [
                  const CircleAvatar(
                    radius: 18,
                    backgroundColor: accent,
                    foregroundColor: Colors.white,
                    child: Text(
                      'SK',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  if (!narrow)
                    const Padding(
                      padding: EdgeInsets.only(left: 10, right: 20),
                      child: Text(
                        'SK_canvas_ZK_studios',
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  Expanded(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          icon(
                            Icons.undo,
                            'Undo',
                            undo.isEmpty ? null : () => history(undo, redo),
                          ),
                          icon(
                            Icons.redo,
                            'Redo',
                            redo.isEmpty ? null : () => history(redo, undo),
                          ),
                          icon(
                            Icons.folder_open,
                            'Open JSON or kit',
                            () => guarded(openFile),
                          ),
                          icon(
                            Icons.save_outlined,
                            'Save JSON',
                            () => guarded(
                              () => saveText('canvas.json', p.encode()),
                            ),
                          ),
                          TextButton(
                            onPressed: () => guarded(kitsPanel),
                            child: const Text('Kits'),
                          ),
                          TextButton(
                            onPressed: () => guarded(teamPanel),
                            child: Text(team.joined ? 'Team •' : 'Team'),
                          ),
                          TextButton(
                            onPressed: () => guarded(marketPanel),
                            child: const Text('Market'),
                          ),
                          TextButton(
                            onPressed: () => guarded(deployPanel),
                            child: const Text('Deploy'),
                          ),
                          TextButton(
                            onPressed: () => guarded(jsonPanel),
                            child: const Text('JSON'),
                          ),
                          TextButton(
                            onPressed: () => guarded(() => newScreen()),
                            child: const Text('New'),
                          ),
                        ],
                      ),
                    ),
                  ),
                  icon(
                      Icons.code,
                      'View code',
                      () =>
                          guarded(() => showCanvasCode(context, p, saveText))),
                  FilledButton(
                    onPressed: () => guarded(exportPanel),
                    child: const Text('Export'),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: Row(
                children: [
                  if (!narrow) SizedBox(width: 212, child: palette()),
                  Expanded(child: workspace(narrow)),
                  if (!narrow) SizedBox(width: 282, child: inspector()),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
