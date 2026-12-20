import 'package:flutter/material.dart';

import '../models.dart';
import '../state.dart';
import '../theme.dart';
import 'member_dialog.dart';

class NewGroupScreen extends StatefulWidget {
  const NewGroupScreen({super.key});

  @override
  State<NewGroupScreen> createState() => _NewGroupScreenState();
}

class _NewGroupScreenState extends State<NewGroupScreen> {
  final _name = TextEditingController();
  GroupKind _kind = GroupKind.house;
  final List<Member> _members = [];

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _addMember() async {
    final state = AppScope.read(context);
    final m = await showMemberDialog(context, newId: state.newId());
    if (m != null) setState(() => _members.add(m));
  }

  void _create() {
    final name = _name.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Give the group a name.')));
      return;
    }
    if (_members.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Add at least one other person.')));
      return;
    }
    final g = AppScope.read(context).createGroup(name, _kind, _members);
    Navigator.pop(context, g);
  }

  @override
  Widget build(BuildContext context) {
    final hint = switch (_kind) {
      GroupKind.house => 'e.g. Rumah Seksyen 7',
      GroupKind.trip => 'e.g. Cameron Highlands trip',
      GroupKind.club => 'e.g. IT Society Family Day',
    };
    return Scaffold(
      appBar: AppBar(title: const Text('New group')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('What is this group for?', style: TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 10),
          SegmentedButton<GroupKind>(
            showSelectedIcon: false,
            segments: [
              for (final k in GroupKind.values)
                ButtonSegment(value: k, label: Text(k.label), icon: Icon(groupIcon(k))),
            ],
            selected: {_kind},
            onSelectionChanged: (s) => setState(() => _kind = s.first),
          ),
          const SizedBox(height: 20),
          TextField(
            controller: _name,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(labelText: 'Group name', hintText: hint),
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              const Expanded(child: Text('People', style: TextStyle(fontWeight: FontWeight.w700))),
              TextButton.icon(onPressed: _addMember, icon: const Icon(Icons.person_add_alt_1_rounded), label: const Text('Add person')),
            ],
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Avatar(name: AppScope.of(context).profile.name, isMe: true),
            title: const Text('You'),
          ),
          for (final m in _members)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Avatar(name: m.name),
              title: Text(m.name),
              subtitle: Text(m.phone.isEmpty ? 'No phone number' : m.phone),
              trailing: IconButton(
                tooltip: 'Remove',
                icon: const Icon(Icons.close_rounded),
                onPressed: () => setState(() => _members.remove(m)),
              ),
            ),
          const SizedBox(height: 8),
          const Text(
            'Friends do not need the app. In version 1 they can see their balance and pay from a shared link.',
            style: TextStyle(color: KK.soft, fontSize: 13),
          ),
          const SizedBox(height: 24),
          FilledButton(onPressed: _create, child: const Text('Create group')),
        ],
      ),
    );
  }
}
