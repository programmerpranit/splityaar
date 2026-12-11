import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme.dart';
import '../data/models.dart';
import '../data/providers.dart';
import '../l10n/strings.dart';
import '../widgets/common.dart';
import 'group_screen.dart';

class CreateGroupScreen extends ConsumerStatefulWidget {
  const CreateGroupScreen({super.key});

  @override
  ConsumerState<CreateGroupScreen> createState() => _CreateGroupScreenState();
}

class _CreateGroupScreenState extends ConsumerState<CreateGroupScreen> {
  final _name = TextEditingController();
  final _upi = TextEditingController();
  final _people = TextEditingController();
  GroupType _type = GroupType.flat;
  String _color = NoteColor.all.first.key;
  String? _upiError;

  @override
  void initState() {
    super.initState();
    _upi.text = ref.read(defaultUpiProvider);
  }

  void _create() {
    final s = S.of(context);
    final user = ref.read(authStateProvider).value;
    if (user == null || _name.text.trim().isEmpty) return;
    final upi = _upi.text.trim();
    if (upi.isNotEmpty && !looksLikeUpiId(upi)) {
      setState(() => _upiError = s.t('invalidUpi'));
      return;
    }
    if (upi.isNotEmpty) ref.read(defaultUpiProvider.notifier).set(upi);
    final id = ref.read(repoProvider).createGroup(
          uid: user.uid,
          myName: (user.displayName ?? '').trim().isEmpty
              ? s.t('you')
              : user.displayName!.trim(),
          myUpiId: upi.isEmpty ? null : upi,
          name: _name.text.trim(),
          type: _type,
          colorKey: _color,
          ghostNames: _people.text.split(','),
        );
    Navigator.pushReplacement(context,
        MaterialPageRoute(builder: (_) => GroupScreen(groupId: id)));
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(s.t('newGroup'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          TextField(
            controller: _name,
            autofocus: true,
            textCapitalization: TextCapitalization.words,
            decoration: InputDecoration(labelText: s.t('groupName')),
            onChanged: (_) => setState(() {}),
          ),
          SectionTitle(s.t('groupType')),
          Wrap(
            spacing: 8,
            children: [
              for (final t in GroupType.values)
                ChoiceChip(
                  label: Text(s.t(switch (t) {
                    GroupType.flat => 'typeFlat',
                    GroupType.trip => 'typeTrip',
                    GroupType.other => 'typeOther',
                  })),
                  selected: _type == t,
                  showCheckmark: false,
                  onSelected: (_) => setState(() => _type = t),
                ),
            ],
          ),
          SectionTitle(s.t('color')),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final c in NoteColor.all)
                Semantics(
                  label: c.label,
                  selected: _color == c.key,
                  button: true,
                  child: GestureDetector(
                    onTap: () => setState(() => _color = c.key),
                    child: Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: c.tint,
                        shape: BoxShape.circle,
                        border: Border.all(
                            color: Brand.ink, width: _color == c.key ? 4 : 2),
                      ),
                      child: Center(
                        child: Container(
                          width: 18,
                          height: 18,
                          decoration: BoxDecoration(
                              color: c.accent, shape: BoxShape.circle),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 20),
          TextField(
            controller: _upi,
            keyboardType: TextInputType.emailAddress,
            autocorrect: false,
            decoration: InputDecoration(
              labelText: s.t('yourUpi'),
              helperText: s.t('upiHelp'),
              errorText: _upiError,
            ),
            onChanged: (_) => setState(() => _upiError = null),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _people,
            textCapitalization: TextCapitalization.words,
            decoration: InputDecoration(
              labelText: s.t('addPeople'),
              hintText: s.t('addPeopleHint'),
            ),
          ),
          const SizedBox(height: 28),
          PressButton(
            label: s.t('create'),
            onPressed: _name.text.trim().isEmpty ? null : _create,
          ),
        ],
      ),
    );
  }
}
