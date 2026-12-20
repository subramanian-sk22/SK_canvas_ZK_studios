part of 'main.dart';

extension StudioTeam on _StudioState {
  Future<void> sync() async {
    if (!mounted || !team.joined || conflict || syncing) return;
    syncing = true;
    final room = team.room;
    bool active() => mounted && room == team.room;
    try {
      if (dirty) {
        final sent = p;
        final result = await team.call('write', {
          'rev': team.revision,
          'project': sent.data,
        });
        if (!active()) return;
        if (result['conflict'] == true) {
          final latest = await team.call('read');
          if (!active()) return;
          final remote = SKCanvasProject.fromJson(latest['project']);
          try {
            final merged = merge(base!, p, remote);
            base = remote;
            team.revision = latest['rev'];
            p = merged;
            dirty = !equal(p.data, remote.data);
            selected = -1;
            epoch++;
            undo.clear();
            redo.clear();
          } catch (_) {
            conflict = true;
            status = 'Conflict · open Team';
          }
        } else {
          team.revision = result['rev'];
          base = sent;
          dirty = p != sent;
        }
      } else {
        final state = await team.call('state');
        if (!active()) return;
        team.role = state['role'];
        if (!dirty && team.revision != state['rev']) {
          final latest = await team.call('read');
          if (!active()) return;
          if (!dirty) {
            p = SKCanvasProject.fromJson(latest['project']);
            base = p;
            team.revision = latest['rev'];
            selected = -1;
            epoch++;
            undo.clear();
            redo.clear();
          }
        }
      }
      if (!active()) return;
      final users = await team.call('cursor', {
        'x': pointer?.dx,
        'y': pointer?.dy,
      });
      if (active())
        refresh(() {
          peers = users;
          if (!conflict)
            status = dirty
                ? 'Saving…'
                : 'Live · ${team.role} · ${peers.length} peers';
        });
    } catch (e) {
      if (active())
        refresh(() {
          status = 'Sync paused · open Team';
          if (e.toString().contains('denied') ||
              e.toString().contains('unavailable') ||
              e.toString().contains('Sign in')) conflict = true;
        });
    } finally {
      syncing = false;
    }
  }

  Future<void> teamPanel() async {
    if (team.user.isEmpty) {
      final op = await menu(
        'Team server',
        [if (!kIsWeb) 'Server address', 'Sign in', 'Register'],
        detail:
            '${team.address}\nUse the bundled server for collaboration. Register with the code provided by its host.',
      );
      if (op == null) return;
      if (op == 'Server address') {
        final value = await prompt('HTTPS origin', value: team.address);
        if (value != null) {
          team.connection.close();
          team = Team()..address = value.trim();
        }
        return;
      }
      final user = await prompt('Username');
      if (user == null) return;
      final password = await prompt(
        'Password',
        hidden: true,
        help: '12–128 characters',
      );
      if (password == null) return;
      final code = op == 'Register'
          ? await prompt('Registration code', hidden: true)
          : '';
      if (code == null) return;
      final result = await team.call(op == 'Register' ? 'register' : 'login', {
        'username': user,
        'password': password,
        'code': code,
      });
      team.user = result['user'];
      note('Signed in as ${team.user}');
    }
    if (!team.joined) {
      final profile = await team.call('me');
      final rooms = profile['rooms'] as List;
      final options = [
        for (int i = 0; i < rooms.length; i++)
          '${i + 1}. ${rooms[i]["name"]} · ${rooms[i]["role"]}',
      ];
      final op = await menu('${team.user} · Workspaces', [
        'Create from canvas',
        ...options,
        'Sign out',
      ]);
      if (op == null) return;
      if (op == 'Sign out') {
        await team.call('logout');
        team.user = '';
        note('Signed out');
        return;
      }
      dynamic result;
      if (op == 'Create from canvas') {
        final name = await prompt('Workspace name', value: p.name);
        if (name == null) return;
        result = await team.call('create', {'name': name, 'project': p.data});
      } else {
        result = await team.call('read', {
          'token': rooms[options.indexOf(op)]['id'],
        });
      }
      final project = SKCanvasProject.fromJson(result['project']);
      refresh(() {
        personal = p;
        p = project;
        base = p;
        team.room = result['id'];
        team.role = result['role'];
        team.revision = result['rev'];
        undo.clear();
        redo.clear();
        selected = -1;
        epoch++;
        status = 'Connected';
        dirty = false;
        conflict = false;
      });
      return;
    }
    final op = await menu(
        '${team.user} · ${team.role}',
        [
          if (conflict) 'Reload shared version',
          'Download my JSON',
          if (team.owner) 'Manage members',
          'Leave workspace',
        ],
        detail:
            '$status. Save your JSON before discarding any unsynced edits.');
    if (op == null) return;
    if (op == 'Download my JSON') return saveText('backup.json', p.encode());
    if (op == 'Leave workspace') {
      if ((dirty || conflict) &&
          await menu('Discard unsynced edits?', ['Leave anyway']) == null)
        return;
      refresh(() {
        team.leave();
        p = personal!;
        personal = null;
        base = null;
        selected = -1;
        undo.clear();
        redo.clear();
        peers = [];
        conflict = false;
        dirty = false;
        epoch++;
        status = 'Local draft';
      });
      return;
    }
    if (op == 'Reload shared version') {
      final latest = await team.call('read');
      refresh(() {
        p = SKCanvasProject.fromJson(latest['project']);
        base = p;
        team.revision = latest['rev'];
        team.role = latest['role'];
        conflict = false;
        dirty = false;
        undo.clear();
        redo.clear();
        selected = -1;
        epoch++;
      });
      return;
    }
    final result = await team.call('members');
    final name = await prompt(
      'Registered username',
      help: (result['members'] as List)
          .map((m) => '${m["user"]} (${m["role"]})')
          .join(', '),
    );
    if (name == null) return;
    final role = await menu('Access for $name', ['editor', 'viewer', 'remove']);
    if (role == null) return;
    await team.call('member', {'username': name, 'role': role});
    note('Membership updated');
  }

  Future<void> marketPanel() async {
    if (!team.joined)
      throw StateError('Open a workspace to browse its server marketplace.');
    final entries = await team.call('browse') as List;
    final labels = [
      for (int i = 0; i < entries.length; i++)
        '${i + 1} · ${entries[i]["name"]} ${entries[i]["version"]} — ${entries[i]["author"]}',
    ];
    final choice = await menu(
      'Marketplace',
      [if (team.owner) 'Publish this canvas', ...labels],
      detail:
          'Kits are visible across this server. Installed copies appear under Kits.',
    );
    if (choice == null) return;
    if (choice == 'Publish this canvas') {
      final license = await prompt(
        'Redistribution terms',
        help: 'Publish only material you are allowed to redistribute.',
      );
      if (license == null) return;
      final version = await prompt('Version', value: '1.0.0');
      if (version == null) return;
      await team.call('publish', {
        'kit': kit(p)..['version'] = version,
        'license': license,
      });
      note('Kit published');
      return;
    }
    final entry = entries[labels.indexOf(choice)];
    final op = await menu(
        entry['name'],
        [
          'Install',
          if (entry['own'] == true) 'Unpublish',
        ],
        detail: entry['license']);
    if (op == null) return;
    if (op == 'Unpublish') {
      await team.call('unpublish', {'id': entry['id']});
      note('Removed listing');
      return;
    }
    final data = await team.call('install', {'id': entry['id']});
    final saved = await prefs.setString(
      'kit:${entry["id"]} · ${data["name"]}',
      jsonEncode(data),
    );
    note(saved ? 'Installed in Kits' : 'Not enough local storage');
  }

  Future<void> deployPanel() async {
    if (!team.joined)
      throw StateError(
        'Join a workspace to deploy, or use Export for source files.',
      );
    final result = await team.call('releases'), items = result['items'] as List;
    final labels = [
      for (int i = 0; i < items.length; i++)
        'Restore ${i + 1} · ${items[i]["label"]}',
    ];
    final op = await menu(
      'Private web releases',
      [
        if (team.owner) 'Deploy current version',
        if (result['active'] != null) 'Copy active link',
        if (team.owner) ...labels,
        if (team.owner && result['active'] != null) 'Take offline',
      ],
      detail:
          'Only signed-in workspace members can open this link. Sign in through the browser first.',
    );
    if (op == null) return;
    if (op == 'Deploy current version') {
      if (dirty || conflict)
        throw StateError('Wait for sync before deploying.');
      final label = await prompt('Release name');
      if (label == null) return;
      await team.call('deploy', {'label': label, 'rev': team.revision});
    } else if (op == 'Copy active link') {
      await Clipboard.setData(
        ClipboardData(text: '${team.address}/app/${team.room}'),
      );
      note('Link copied');
      return;
    } else {
      await team.call('activate', {
        'id': op == 'Take offline' ? null : items[labels.indexOf(op)]['id'],
      });
    }
    note('Release updated');
  }
}
