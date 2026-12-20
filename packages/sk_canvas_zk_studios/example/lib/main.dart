import 'dart:convert';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:sk_canvas_zk_studios/sk_canvas_zk_studios.dart';
import 'package:sk_canvas_zk_studios/studio.dart';
import 'browser.dart' if (dart.library.io) 'device.dart';

void main() => runApp(MaterialApp(
      title: 'SK_canvas_ZK_studios',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xff5542ce)),
          useMaterial3: true),
      home: const Studio(),
    ));

class Studio extends StatefulWidget {
  const Studio({super.key});
  @override
  State<Studio> createState() => _StudioState();
}

class _StudioState extends State<Studio> {
  SKCanvasProject p = SKCanvasProject.blank(height: 844);
  final past = <SKCanvasProject>[];
  final board = GlobalKey();
  int selected = -1;
  bool preview = false;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) newCanvas();
    });
  }

  void note(Object e) => ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(e.toString())));
  Future<void> newCanvas() async {
    final project = await chooseScreen(context);
    if (mounted && project != null) commit(project, -1);
  }

  Future<void> open() async {
    try {
      final files = await FilePicker.platform.pickFiles(withData: true);
      if (!mounted || files == null) return;
      final bytes = files.files.single.bytes;
      if (bytes == null || bytes.length > 19000000)
        throw const FormatException('Choose a canvas JSON under 19 MB.');
      commit(SKCanvasProject.decode(utf8.decode(bytes)), -1);
    } catch (e) {
      if (mounted) note(e);
    }
  }

  void commit(SKCanvasProject next, int index) {
    try {
      final checked = next.copy();
      setState(() {
        past.add(p);
        if (past.length > 40) past.removeAt(0);
        p = checked;
        selected = index;
        preview = false;
      });
    } catch (e) {
      note(e);
    }
  }

  void add(String kind, [Offset? at]) {
    final q = p.copy();
    final layer = skLayer(kind);
    final shift = 18 + 12 * (q.layers.length % 8);
    layer['x'] = (at?.dx.round() ?? shift)
        .clamp(0, (p.width - layer['w']).clamp(0, p.width).toInt());
    layer['y'] = (at?.dy.round() ?? shift)
        .clamp(0, (p.height - layer['h']).clamp(0, p.height).toInt());
    q.layers.add(layer);
    commit(q, q.layers.length - 1);
  }

  void change(String key, dynamic value) {
    final q = p.copy();
    final layer = q.layers[selected];
    layer[key] = value;
    if (key == 'fill' && layer['look'] == 'Text') layer['look'] = 'Solid';
    if (layer['shape'] == 'Circle') {
      if (key == 'h') {
        layer['w'] = value;
      } else {
        layer['h'] = layer['w'];
      }
    }
    commit(q, selected);
  }

  Widget settings() {
    final layer = selected < 0 ? null : p.layers[selected];
    Widget input(String key, String label, {bool number = false}) => SizedBox(
        width: number ? 104 : 224,
        child: TextFormField(
          key: ValueKey('$selected:$key:${layer![key]}'),
          initialValue: layer[key].toString(),
          keyboardType: number
              ? const TextInputType.numberWithOptions(signed: true)
              : TextInputType.text,
          decoration: InputDecoration(
              labelText: label,
              border: const OutlineInputBorder(),
              isDense: true),
          onFieldSubmitted: (s) {
            if (number && int.tryParse(s) == null) {
              note('Enter a whole number');
              return;
            }
            change(key, number ? int.parse(s) : s);
          },
        ));
    return Wrap(
        spacing: 8,
        runSpacing: 10,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          SKColorField('Canvas color', p.background, (v) {
            final q = p.copy();
            q.data['background'] = v;
            commit(q, selected);
          }),
          if (layer != null) ...[
            SKColorField('Fill', layer['fill'], (v) => change('fill', v)),
            SKColorField('Text', layer['ink'], (v) => change('ink', v)),
            input('text', 'Label · Enter to apply'),
            if (layer['type'] == 'Button') input('message', 'Message on tap'),
            for (final k in const {
              'x': 'X',
              'y': 'Y',
              'w': 'Width',
              'h': 'Height',
              'radius': 'Radius',
              'font': 'Font size'
            }.entries)
              input(k.key, k.value, number: true),
            DropdownButton<String>(
                value: layer['shape'],
                items: [
                  for (final s in [
                    'Box',
                    'Rounded',
                    'Circle',
                    'Pill',
                    'Oval',
                    ...skCanvasPaths.keys,
                    'Custom'
                  ])
                    DropdownMenuItem(value: s, child: Text(s))
                ],
                onChanged: (v) => change('shape', v)),
            DropdownButton<String>(
                value: layer['icon'],
                items: [
                  for (final s in skCanvasIcons.keys)
                    DropdownMenuItem(value: s, child: Text(s))
                ],
                onChanged: (v) => change('icon', v)),
            IconButton(
                tooltip: 'Delete layer',
                icon: const Icon(Icons.delete_outline),
                onPressed: () {
                  final q = p.copy();
                  q.layers.removeAt(selected);
                  commit(q, -1);
                }),
          ],
          for (int i = p.layers.length - 1; i >= 0; i--)
            ListTile(
                dense: true,
                selected: selected == i,
                title: Text(
                    '${i + 1}  ${p.layers[i]['type']}  ${p.layers[i]['text']}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis),
                onTap: () => setState(() => selected = i)),
        ]);
  }

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).width < 820;
    return Scaffold(
      appBar:
          AppBar(title: Text(compact ? 'SK' : 'SK Canvas Studio'), actions: [
        IconButton(
            tooltip: 'New canvas',
            onPressed: newCanvas,
            icon: const Icon(Icons.add_box_outlined)),
        IconButton(
            tooltip: 'Open JSON',
            onPressed: open,
            icon: const Icon(Icons.folder_open)),
        IconButton(
            tooltip: 'Undo',
            onPressed: past.isEmpty
                ? null
                : () => setState(() {
                      p = past.removeLast();
                      selected = -1;
                      preview = false;
                    }),
            icon: const Icon(Icons.undo)),
        IconButton(
            tooltip: preview ? 'Design' : 'Preview',
            onPressed: () => setState(() => preview = !preview),
            icon: Icon(preview ? Icons.edit : Icons.play_arrow)),
        FilledButton.icon(
            onPressed: () async {
              try {
                await showCanvasCode(context, p,
                    (name, data) => saveBytes(name, utf8.encode(data)));
              } catch (e) {
                if (mounted) note(e);
              }
            },
            icon: const Icon(Icons.code),
            label: const Text('Code')),
        const SizedBox(width: 8)
      ]),
      body: SafeArea(
          child: Column(children: [
        if (!preview)
          SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.all(8),
              child: Row(children: [
                OutlinedButton.icon(
                    onPressed: newCanvas,
                    icon: const Icon(Icons.dashboard_customize_outlined),
                    label: const Text('Samples')),
                const SizedBox(width: 6),
                for (final kind in skCanvasTypes)
                  Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      child: Draggable<String>(
                          data: kind,
                          feedback: Material(child: Chip(label: Text(kind))),
                          child: OutlinedButton(
                              onPressed: () => add(kind), child: Text(kind)))),
              ])),
        Expanded(
            child: Row(children: [
          Expanded(
              child: ColoredBox(
                  color: const Color(0xffebeef6),
                  child: Center(
                      child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: FittedBox(
                              fit: BoxFit.contain,
                              child: DragTarget<String>(
                                onWillAcceptWithDetails: (_) => !preview,
                                onAcceptWithDetails: (d) => add(
                                    d.data,
                                    (board.currentContext!.findRenderObject()
                                            as RenderBox)
                                        .globalToLocal(d.offset)),
                                builder: (_, a, b) => SizedBox(
                                    key: board,
                                    width: p.width,
                                    height: p.height,
                                    child: preview
                                        ? SKCanvas(project: p)
                                        : SKCanvasEditor(
                                            project: p,
                                            selected: selected,
                                            onSelect: (i) =>
                                                setState(() => selected = i),
                                            onChanged: (q) =>
                                                commit(q, selected))),
                              )))))),
          if (!compact && !preview)
            SizedBox(
                width: 270,
                child: SingleChildScrollView(
                    padding: const EdgeInsets.all(12), child: settings())),
        ])),
        if (compact && !preview)
          SizedBox(
              height: (MediaQuery.sizeOf(context).height * .23)
                  .clamp(70, 185)
                  .toDouble(),
              child: SingleChildScrollView(
                  padding: const EdgeInsets.all(8), child: settings())),
      ])),
    );
  }
}
