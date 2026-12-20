import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'project.dart';
import 'canvas.dart';
import 'samples.dart';
import 'source_export.dart';

String _hex(Color color) =>
    '#${(color.value & 0xffffff).toRadixString(16).padLeft(6, '0')}';

/// A visual RGB color control. Only the project file stores hex values.
class SKColorField extends StatelessWidget {
  final String label, value;
  final ValueChanged<String> onChanged;
  const SKColorField(this.label, this.value, this.onChanged, {super.key});
  @override
  Widget build(BuildContext context) {
    final initial =
        Color(int.parse(value.substring(1), radix: 16) | 0xff000000);
    return OutlinedButton.icon(
        style: OutlinedButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            minimumSize: const Size(0, 48),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12))),
        icon: _swatch(initial, 24),
        label: Text(label),
        onPressed: () async {
          var hsv = HSVColor.fromColor(initial);
          final chosen = await showDialog<String>(
              context: context,
              builder: (ctx) => StatefulBuilder(builder: (ctx, update) {
                    final color = hsv.toColor();
                    return AlertDialog(
                        title: Text('Choose ${label.toLowerCase()}'),
                        content: SizedBox(
                            width: 312,
                            child: SingleChildScrollView(
                                child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                  Row(children: [
                                    Expanded(child: _swatch(initial, 42)),
                                    const Padding(
                                        padding: EdgeInsets.all(10),
                                        child: Icon(Icons.arrow_forward)),
                                    Expanded(child: _swatch(color, 42))
                                  ]),
                                  const SizedBox(height: 16),
                                  LayoutBuilder(builder: (_, bounds) {
                                    const h = 146.0;
                                    final w = bounds.maxWidth;
                                    void pick(Offset pos) =>
                                        update(() => hsv = hsv
                                            .withSaturation((pos.dx / w)
                                                .clamp(0.0, 1.0)
                                                .toDouble())
                                            .withValue((1 - pos.dy / h)
                                                .clamp(0.0, 1.0)
                                                .toDouble()));
                                    return GestureDetector(
                                        onPanDown: (d) => pick(d.localPosition),
                                        onPanUpdate: (d) =>
                                            pick(d.localPosition),
                                        child: SizedBox(
                                            height: h,
                                            width: w,
                                            child: Stack(
                                                fit: StackFit.expand,
                                                children: [
                                                  DecoratedBox(
                                                      decoration: BoxDecoration(
                                                          gradient:
                                                              LinearGradient(
                                                                  colors: [
                                                        Colors.white,
                                                        HSVColor.fromAHSV(1,
                                                                hsv.hue, 1, 1)
                                                            .toColor()
                                                      ]))),
                                                  const DecoratedBox(
                                                      decoration: BoxDecoration(
                                                          gradient: LinearGradient(
                                                              begin: Alignment
                                                                  .topCenter,
                                                              end: Alignment
                                                                  .bottomCenter,
                                                              colors: [
                                                        Colors.transparent,
                                                        Colors.black
                                                      ]))),
                                                  Positioned(
                                                      left: hsv.saturation * w -
                                                          8,
                                                      top: (1 - hsv.value) * h -
                                                          8,
                                                      child: Container(
                                                          width: 16,
                                                          height: 16,
                                                          decoration: BoxDecoration(
                                                              shape: BoxShape
                                                                  .circle,
                                                              border:
                                                                  Border.all(
                                                                      color: Colors
                                                                          .white,
                                                                      width: 2),
                                                              boxShadow: const [
                                                                BoxShadow(
                                                                    color: Colors
                                                                        .black45,
                                                                    blurRadius:
                                                                        3)
                                                              ]))),
                                                ])));
                                  }),
                                  Semantics(
                                      label: 'Hue',
                                      child: DecoratedBox(
                                          decoration: BoxDecoration(
                                              gradient: LinearGradient(colors: [
                                                for (int i = 0; i <= 6; i++)
                                                  HSVColor.fromAHSV(
                                                          1, i * 60.0, 1, 1)
                                                      .toColor()
                                              ]),
                                              borderRadius:
                                                  BorderRadius.circular(28)),
                                          child: Slider(
                                              value: hsv.hue,
                                              max: 360,
                                              thumbColor: Colors.white,
                                              activeColor: Colors.transparent,
                                              inactiveColor: Colors.transparent,
                                              onChanged: (v) => update(() => hsv = hsv
                                                  .withHue(v)
                                                  .withSaturation(
                                                      hsv.saturation == 0
                                                          ? 1
                                                          : hsv.saturation)
                                                  .withValue(hsv.value == 0
                                                      ? 1
                                                      : hsv.value))))),
                                  const SizedBox(height: 12),
                                  Wrap(spacing: 8, runSpacing: 8, children: [
                                    for (final c in const [
                                      0xffffff,
                                      0x18182b,
                                      0x64748b,
                                      0x5542ce,
                                      0x9333ea,
                                      0x2563eb,
                                      0x06b6d4,
                                      0x059669,
                                      0x84cc16,
                                      0xfacc15,
                                      0xf97316,
                                      0xef4444,
                                      0xec4899,
                                      0xfce7f3
                                    ])
                                      InkWell(
                                          onTap: () => update(() => hsv =
                                              HSVColor.fromColor(
                                                  Color(0xff000000 | c))),
                                          child: _swatch(
                                              Color(0xff000000 | c), 32))
                                  ]),
                                ]))),
                        actions: [
                          TextButton(
                              onPressed: () => Navigator.pop(ctx),
                              child: const Text('Cancel')),
                          FilledButton(
                              onPressed: () => Navigator.pop(ctx, _hex(color)),
                              child: const Text('Apply'))
                        ]);
                  }));
          if (chosen != null && context.mounted) onChanged(chosen);
        });
  }

  Widget _swatch(Color c, double size) => Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
          color: c,
          border: Border.all(color: Colors.black26),
          borderRadius: BorderRadius.circular(8)));
}

/// Pick a starting screen without changing a previous draft on dismissal.
Future<SKCanvasProject?> chooseScreen(BuildContext context,
    {String? resume}) async {
  const screens = [
    ('Phone', 390, 844, Icons.phone_iphone),
    ('Compact phone', 360, 640, Icons.smartphone),
    ('Tablet', 768, 1024, Icons.tablet_mac),
    ('Desktop', 1440, 900, Icons.desktop_windows)
  ];
  final samples = {
    for (final sample in SKScreenSample.values) sample: sample.create()
  };
  var index = 0;
  final w = TextEditingController(text: '390'),
      h = TextEditingController(text: '844');
  final route = DialogRoute<SKCanvasProject>(
      context: context,
      builder: (ctx) => StatefulBuilder(builder: (ctx, update) {
            final x = int.tryParse(w.text) ?? 0, y = int.tryParse(h.text) ?? 0;
            return AlertDialog(
                title: const Text('Choose your canvas'),
                content: SizedBox(
                    width: 410,
                    child: SingleChildScrollView(
                        child:
                            Column(mainAxisSize: MainAxisSize.min, children: [
                      if (resume != null)
                        ListTile(
                            leading: const Icon(Icons.history),
                            title: Text(resume),
                            onTap: () => Navigator.pop(ctx)),
                      const Align(
                          alignment: Alignment.centerLeft,
                          child: Text('Ready-made screens',
                              style: TextStyle(fontWeight: FontWeight.w700))),
                      const SizedBox(height: 8),
                      SizedBox(
                          height: 185,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: SKScreenSample.values.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(width: 10),
                            itemBuilder: (_, i) {
                              final sample = SKScreenSample.values[i];
                              final project = samples[sample]!;
                              return SizedBox(
                                  width: 100,
                                  child: OutlinedButton(
                                    style: OutlinedButton.styleFrom(
                                        padding: const EdgeInsets.all(6)),
                                    onPressed: () =>
                                        Navigator.pop(ctx, sample.create()),
                                    child: Column(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          Expanded(
                                            child: ExcludeFocus(
                                                child: ExcludeSemantics(
                                                    child: IgnorePointer(
                                                        child: FittedBox(
                                                            child: SKCanvas(
                                                                project:
                                                                    project))))),
                                          ),
                                          const SizedBox(height: 5),
                                          Text(sample.title,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                  fontSize: 12)),
                                        ]),
                                  ));
                            },
                          )),
                      const Divider(height: 24),
                      const Align(
                          alignment: Alignment.centerLeft,
                          child: Text('Blank canvas',
                              style: TextStyle(fontWeight: FontWeight.w700))),
                      for (var i = 0; i < screens.length; i++)
                        ListTile(
                            selected: index == i,
                            selectedTileColor:
                                Theme.of(ctx).colorScheme.secondaryContainer,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14)),
                            leading: Icon(screens[i].$4),
                            title: Text(screens[i].$1),
                            subtitle:
                                Text('${screens[i].$2} × ${screens[i].$3}'),
                            trailing: index == i
                                ? const Icon(Icons.check_circle)
                                : null,
                            onTap: () => update(() {
                                  index = i;
                                  w.text = screens[i].$2.toString();
                                  h.text = screens[i].$3.toString();
                                })),
                      const SizedBox(height: 14),
                      Row(children: [
                        for (final c in [w, h])
                          Expanded(
                              child: Padding(
                                  padding: const EdgeInsets.all(4),
                                  child: TextField(
                                      controller: c,
                                      keyboardType: TextInputType.number,
                                      inputFormatters: [
                                        FilteringTextInputFormatter.digitsOnly
                                      ],
                                      onChanged: (_) =>
                                          update(() => index = -1),
                                      decoration: InputDecoration(
                                          labelText:
                                              c == w ? 'Width' : 'Height',
                                          border:
                                              const OutlineInputBorder())))),
                        IconButton(
                            tooltip: 'Rotate',
                            onPressed: () => update(() {
                                  final t = w.text;
                                  w.text = h.text;
                                  h.text = t;
                                  index = -1;
                                }),
                            icon: const Icon(Icons.screen_rotation))
                      ]),
                      if (x < 1 || y < 1 || math.max(x, y) > 100000)
                        const Text('Enter dimensions from 1 to 100000.'),
                    ]))),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('Cancel')),
                  FilledButton(
                      onPressed: x < 1 || y < 1 || math.max(x, y) > 100000
                          ? null
                          : () => Navigator.pop(
                              ctx, SKCanvasProject.blank(width: x, height: y)),
                      child: const Text('Start designing'))
                ]);
          }));
  // Dialog fields stay mounted until the exit transition finishes.
  final result = await Navigator.of(context).push(route);
  route.completed.whenComplete(() {
    w.dispose();
    h.dispose();
  });
  return result;
}

typedef SKSaveText = Future<void> Function(String name, String text);

Future<void> showCanvasCode(
    BuildContext context, SKCanvasProject project, SKSaveText save) async {
  final renderer = await rootBundle.loadString(rendererAsset);
  if (!context.mounted) return;
  var page = 0;
  final files = ['main.dart', 'canvas_model.dart', 'canvas.json'];
  final sources = <int, String>{};
  var message = '';
  await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(builder: (ctx, update) {
            final code = sources.putIfAbsent(
                page,
                () => switch (page) {
                      0 => flutterSource(project, renderer),
                      1 => modelSource(project),
                      _ => project.encode()
                    });
            Future<void> action(bool copy) async {
              final file = files[page];
              try {
                if (copy) {
                  await Clipboard.setData(ClipboardData(text: code));
                } else {
                  await save(file, code);
                }
                if (ctx.mounted)
                  update(() => message = copy ? 'Copied $file' : '');
              } catch (e) {
                if (ctx.mounted) update(() => message = '$e');
              }
            }

            return Dialog(
                insetPadding: const EdgeInsets.all(12),
                child: SizedBox(
                    width: 860,
                    height: 680,
                    child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(children: [
                                Expanded(
                                    child: Text(files[page],
                                        style: Theme.of(ctx)
                                            .textTheme
                                            .titleLarge)),
                                CloseButton(onPressed: () => Navigator.pop(ctx))
                              ]),
                              Wrap(spacing: 6, children: [
                                for (int i = 0; i < 3; i++)
                                  ChoiceChip(
                                      label: Text(
                                          ['Flutter', 'Dart model', 'JSON'][i]),
                                      selected: page == i,
                                      onSelected: (_) => update(() {
                                            page = i;
                                            message = '';
                                          }))
                              ]),
                              Padding(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 10),
                                  child: Text([
                                    'Paste into lib/main.dart in a Flutter app with Material icons enabled.',
                                    'Use canvasModel as data in Dart.',
                                    'Save to reopen your design later.'
                                  ][page])),
                              Expanded(
                                  child: Container(
                                      width: double.infinity,
                                      padding: const EdgeInsets.all(12),
                                      color: const Color(0xff19182c),
                                      child: SingleChildScrollView(
                                          key: ValueKey(page),
                                          child: SelectableText(
                                              code.length > 24000
                                                  ? '${code.substring(0, 24000)}\n… Preview shortened. Copy or download the full file.'
                                                  : code,
                                              style: const TextStyle(
                                                  color: Color(0xffc5e5ff),
                                                  fontFamily: 'monospace',
                                                  fontSize: 13))))),
                              if (message.isNotEmpty)
                                Text(message,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis),
                              const SizedBox(height: 10),
                              Wrap(spacing: 10, children: [
                                OutlinedButton.icon(
                                    onPressed: () => action(true),
                                    icon: const Icon(Icons.copy),
                                    label: const Text('Copy')),
                                FilledButton.icon(
                                    onPressed: () => action(false),
                                    icon: const Icon(Icons.download),
                                    label: const Text('Download'))
                              ]),
                            ]))));
          }));
}
