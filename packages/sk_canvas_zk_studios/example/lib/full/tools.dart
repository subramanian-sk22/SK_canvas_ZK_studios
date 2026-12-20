part of 'main.dart';

extension StudioTools on _StudioState {
  Future<String?> menu(String title, List<String> choices, {String? detail}) {
    return showDialog<String>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text(title),
        children: [
          if (detail != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
              child: Text(detail),
            ),
          for (final choice in choices)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(ctx, choice),
              child: Text(
                choice,
                style: const TextStyle(
                  color: accent,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
  }

  Future<String?> prompt(
    String title, {
    String value = '',
    bool hidden = false,
    bool lines = false,
    String? help,
  }) async {
    String input = value;
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: SizedBox(
          width: 540,
          child: TextFormField(
            initialValue: value,
            autofocus: true,
            obscureText: hidden,
            autocorrect: !hidden,
            enableSuggestions: !hidden,
            maxLines: lines ? 12 : 1,
            decoration: InputDecoration(helperText: help, helperMaxLines: 3),
            onChanged: (v) => input = v,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, input),
            child: const Text('Continue'),
          ),
        ],
      ),
    );
  }

  Future<void> openFile() async {
    final f = await pickFile();
    if (f == null) return;
    final data = jsonDecode(utf8.decode(f.bytes!)) as SKCanvasMap;
    if (data['format'] == 'bogan-kit-1' ||
        data['format'] == 'bogan-component-1') {
      final q = insertPackage(p, data);
      commit(q, focus: q.layers.length - 1);
    } else {
      commit(SKCanvasProject.fromJson(data), focus: -1);
    }
  }

  Future<void> jsonPanel() async {
    final result = await prompt(
      'Project JSON',
      value: const JsonEncoder.withIndent('  ').convert(p.data),
      lines: true,
    );
    if (result != null) commit(SKCanvasProject.decode(result), focus: -1);
  }

  Future<void> exportPanel() async {
    final target = await menu(
      'Export',
      [
        'View code & copy',
        'Flutter · main.dart',
        'Dart model · canvas_model.dart',
        'Copy Flutter source',
        'Project JSON',
        'HTML',
        'React',
        'Vue',
      ],
      detail:
          'Flutter creates a self-contained main.dart. Dart model saves editable data only. Use JSON to reopen in Studio. HTML, React and Vue send a copy to your team server.',
    );
    if (target == null) return;
    if (target == 'View code & copy')
      return showCanvasCode(context, p, saveText);
    if (target == 'Project JSON') return saveText('canvas.json', p.encode());
    if (target == 'Dart model · canvas_model.dart') {
      return saveText('canvas_model.dart', modelSource(p));
    }
    if (target == 'Flutter · main.dart' || target == 'Copy Flutter source') {
      final snapshot = p;
      final source =
          flutterSource(snapshot, await rootBundle.loadString(rendererAsset));
      if (target == 'Flutter · main.dart') return saveText('main.dart', source);
      await Clipboard.setData(ClipboardData(text: source));
      note('Flutter source copied');
      return;
    }
    if (team.user.isEmpty)
      throw StateError('Sign in from Team to use server adapters.');
    final result = await team.call('export', {
      'project': p.data,
      'target': target,
    });
    await saveText(
      {
        'React': 'SKCanvas.jsx',
        'Vue': 'SKCanvas.vue',
        'HTML': 'index.html',
      }[target]!,
      result['source'],
    );
  }

  Future<void> assetsPanel() async {
    final ids = p.assets.keys.toList();
    final labels = [
      for (final id in ids) '${p.assets[id]["name"]} · ${ids.indexOf(id) + 1}',
    ];
    final option = await menu(
      'Project assets',
      ['Import font or icon', 'Clear font', 'Clear icon', ...labels],
      detail:
          'Select an asset to apply it. SVG and Iconify paths are rasterized. Import only fonts and artwork you may share.',
    );
    if (option == null) return;
    if (option == 'Import font or icon') {
      final file = await pickFile();
      if (file == null) return;
      final assets = await readAssets(file);
      final next = p.copy();
      next.assets.addAll(assets);
      if (assets.length == 1 && current != null)
        next.layers[selected]['${assets.values.first["kind"]}Id'] =
            assets.keys.first;
      commit(next);
      note('Imported ${assets.length} assets');
      return;
    }
    if (option.startsWith('Clear ')) {
      edit((b) => b.remove(option == 'Clear font' ? 'fontId' : 'iconId'));
      return;
    }
    final id = ids[labels.indexOf(option)];
    edit((b) => b['${p.assets[id]["kind"]}Id'] = id);
  }

  Future<void> kitsPanel() async {
    const themes = {
      'Indigo': ['#5542ce', '#191834', '#eeebff'],
      'Ocean': ['#006858', '#123931', '#dcf6ee'],
      'Sunset': ['#b43f19', '#482413', '#ffe9d9'],
      'Graphite': ['#242730', '#12131b', '#edeff3'],
    };
    final saved = prefs.getKeys().where((s) => s.startsWith('kit:')).toList();
    final action = await menu(
      'Design kits',
      [
        ...themes.keys,
        'Copy style',
        'Paste style',
        'Save kit',
        'Import kit',
        'Try Indigo actions',
        ...saved,
      ],
      detail:
          'Palettes recolor the entire canvas. Open a saved kit to insert or remove it.',
    );
    if (action == null) return;
    if (themes.containsKey(action)) {
      final c = themes[action]!, q = p.copy();
      for (final b in q.layers) {
        final strong = ['Button', 'Shape'].contains(b['type']);
        b['fill'] = strong ? c.first : c.last;
        b['ink'] = strong
            ? (['Solid', 'Raised'].contains(b['look']) ? '#ffffff' : c.first)
            : c[1];
      }
      commit(q);
      return;
    }
    if (action == 'Copy style' && current != null) {
      style = {
        for (final k in [
          'fill',
          'ink',
          'radius',
          'font',
          'look',
          'shape',
          'align',
          'points',
        ])
          if (current![k] != null) k: current![k],
      };
      note('Style copied');
      return;
    }
    if (action == 'Paste style') {
      if (style == null) throw StateError('Copy a layer style first.');
      edit((b) {
        b.addAll(style!);
        if (b['shape'] == 'Circle') b['h'] = b['w'];
      });
      return;
    }
    if (action == 'Save kit')
      return saveText('design.bkit', jsonEncode(kit(p)));
    if (action == 'Import kit') return openFile();
    if (action == 'Try Indigo actions') {
      final q = insertPackage(
        p,
        jsonDecode(await rootBundle.loadString('assets/indigo.bkit')),
      );
      commit(q, focus: q.layers.length - 1);
      return;
    }
    if (saved.contains(action)) {
      final op = await menu(action, ['Insert', 'Remove']);
      if (op == 'Remove') {
        await prefs.remove(action);
        return;
      }
      if (op == 'Insert') {
        final q = insertPackage(p, jsonDecode(prefs.getString(action)!));
        commit(q, focus: q.layers.length - 1);
      }
    }
  }
}
