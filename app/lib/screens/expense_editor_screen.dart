import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart' show FirebaseFirestore;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../core/money.dart';
import '../core/theme.dart';
import '../data/models.dart';
import '../data/providers.dart';
import '../data/push.dart';
import '../l10n/strings.dart';
import '../widgets/common.dart';

/// Currencies offered for trip expenses. All use two decimals, so the same
/// paise-style maths works for every one of them.
const currencies = [
  'INR', 'USD', 'EUR', 'GBP', 'AED', 'THB', 'SGD', 'MYR', 'AUD', 'CAD', //
  'CHF', 'NZD', 'HKD', 'LKR', 'NPR', 'QAR', 'SAR', 'OMR',
];

/// Fetches "1 [base] = x rupees" from Frankfurter (free, no key). Returns
/// null when offline or when the API has no rate for that currency.
Future<double?> fetchInrRate(String base) async {
  try {
    final uri = Uri.parse(
        'https://api.frankfurter.dev/v1/latest?base=$base&symbols=INR');
    final res = await http.get(uri).timeout(const Duration(seconds: 8));
    if (res.statusCode != 200) return null;
    final body = jsonDecode(res.body) as Map<String, dynamic>;
    final rate = (body['rates'] as Map<String, dynamic>?)?['INR'];
    return rate is num ? rate.toDouble() : null;
  } catch (_) {
    return null;
  }
}

class ExpenseEditorScreen extends ConsumerStatefulWidget {
  const ExpenseEditorScreen({super.key, required this.groupId, this.existing});
  final String groupId;

  /// The expense being edited, or null for a new one.
  final Expense? existing;

  @override
  ConsumerState<ExpenseEditorScreen> createState() =>
      _ExpenseEditorScreenState();
}

class _ExpenseEditorScreenState extends ConsumerState<ExpenseEditorScreen> {
  final _amount = TextEditingController();
  final _title = TextEditingController();
  final _note = TextEditingController();
  final _rate = TextEditingController();
  final _splitCtl = <String, TextEditingController>{};
  final _payCtl = <String, TextEditingController>{};

  DateTime _date = DateTime.now();
  String _currency = 'INR';
  SplitMode _mode = SplitMode.equal;
  final Set<String> _included = {};
  String? _payer; // single payer
  bool _multiPay = false;
  bool _repeat = false;
  bool _loadingRate = false;
  bool _rateFailed = false;
  bool _initialised = false;
  String? _error;

  @override
  void dispose() {
    for (final c in [_amount, _title, _note, _rate, ..._splitCtl.values, ..._payCtl.values]) {
      c.dispose();
    }
    super.dispose();
  }

  TextEditingController _ctl(Map<String, TextEditingController> map, String id) =>
      map.putIfAbsent(id, () => TextEditingController()..addListener(_refresh));

  void _refresh() => setState(() {});

  void _init(GroupView v) {
    if (_initialised) return;
    _initialised = true;
    _amount.addListener(_refresh);
    _rate.addListener(_refresh);
    final e = widget.existing;
    if (e == null) {
      _payer = v.me?.id;
      _included.addAll(v.members.where((m) => !m.left).map((m) => m.id));
      return;
    }
    _title.text = e.title;
    _note.text = e.note;
    _date = DateTime.fromMillisecondsSinceEpoch(e.date);
    _currency = e.currency;
    _mode = e.splitMode;
    _repeat = e.repeatMonthly;
    if (e.isForeign) {
      _amount.text = plainAmount(e.originalAmount ?? 0);
      _rate.text = (e.rate ?? 0).toString();
    } else {
      _amount.text = plainAmount(e.amountPaise);
    }
    _included.addAll(e.owedBy.keys);
    if (e.paidBy.length == 1) {
      _payer = e.paidBy.keys.first;
    } else {
      _multiPay = true;
      // Show what each person paid in the expense's own currency.
      final shown = e.isForeign
          ? splitByWeights(e.originalAmount ?? 0, e.paidBy)
          : e.paidBy;
      shown.forEach((id, p) => _ctl(_payCtl, id).text = plainAmount(p));
    }
    switch (e.splitMode) {
      case SplitMode.equal:
        break;
      case SplitMode.exact:
        e.splitInput.forEach((id, p) => _ctl(_splitCtl, id).text = plainAmount(p));
      case SplitMode.shares:
        e.splitInput.forEach((id, s) => _ctl(_splitCtl, id).text = '$s');
      case SplitMode.percent:
        e.splitInput.forEach((id, bp) => _ctl(_splitCtl, id).text = plainAmount(bp));
    }
  }

  // ---------- maths ----------

  bool get _foreign => _currency != 'INR';

  /// Amount typed, in minor units of the chosen currency.
  int? get _typed => parseToPaise(_amount.text);

  double? get _rateValue {
    final r = double.tryParse(_rate.text.trim().replaceAll(',', '.'));
    return r != null && r > 0 ? r : null;
  }

  int? get _inrTotal {
    final t = _typed;
    if (t == null) return null;
    if (!_foreign) return t;
    final r = _rateValue;
    return r == null ? null : convertToInrPaise(t, r);
  }

  /// Raw split input per member, in the unit of the mode.
  Map<String, int> _splitInput(List<Member> people) {
    final out = <String, int>{};
    for (final m in people) {
      final text = _splitCtl[m.id]?.text.trim() ?? '';
      switch (_mode) {
        case SplitMode.equal:
          if (_included.contains(m.id)) out[m.id] = 1;
        case SplitMode.exact:
        case SplitMode.percent:
          final v = parseToPaise(text);
          if (v != null) out[m.id] = v;
        case SplitMode.shares:
          final v = int.tryParse(text);
          if (v != null && v > 0) out[m.id] = v;
      }
    }
    return out;
  }

  /// How far the typed split is from the total, in the mode's own unit
  /// (minor units for exact, basis points for percent). 0 means it adds up.
  int _splitGap(Map<String, int> input) {
    final sum = input.values.fold<int>(0, (a, b) => a + b);
    return switch (_mode) {
      SplitMode.exact => (_typed ?? 0) - sum,
      SplitMode.percent => 10000 - sum,
      _ => 0,
    };
  }

  Map<String, int> _payInput(List<Member> people) => {
        for (final m in people)
          if (parseToPaise(_payCtl[m.id]?.text ?? '') != null)
            m.id: parseToPaise(_payCtl[m.id]!.text)!,
      };

  int _payGap(Map<String, int> input) =>
      (_typed ?? 0) - input.values.fold<int>(0, (a, b) => a + b);

  // ---------- actions ----------

  Future<void> _pickDate() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (d != null) setState(() => _date = d);
  }

  Future<void> _setCurrency(String c) async {
    setState(() {
      _currency = c;
      _rateFailed = false;
    });
    if (c == 'INR') return;
    setState(() => _loadingRate = true);
    final r = await fetchInrRate(c);
    if (!mounted || _currency != c) return;
    setState(() {
      _loadingRate = false;
      if (r == null) {
        _rateFailed = true;
      } else {
        _rate.text = r.toStringAsFixed(4).replaceFirst(RegExp(r'0+$'), '');
      }
    });
  }

  void _save(GroupView v, List<Member> people) {
    final s = S.of(context);
    final total = _inrTotal;
    final typed = _typed;
    String? err;
    final splitInput = _splitInput(people);
    final payInput = _payInput(people);
    if (typed == null || total == null || total <= 0) {
      err = s.t('needAmount');
    } else if (_title.text.trim().isEmpty) {
      err = s.t('needTitle');
    } else if (splitInput.isEmpty) {
      err = s.t('needPeople');
    } else if (_splitGap(splitInput) != 0) {
      err = s.t('needSplit');
    } else if (!_multiPay && _payer == null) {
      err = s.t('chooseOne');
    } else if (_multiPay && (payInput.isEmpty || _payGap(payInput) != 0)) {
      err = s.t('needSplit');
    }
    if (err != null) {
      setState(() => _error = err);
      return;
    }

    final inr = total!;
    final owedBy = switch (_mode) {
      SplitMode.equal => splitEqually(inr, splitInput.keys.toList()),
      // Exact amounts are typed in the expense's currency; spreading the
      // rupee total by them keeps every share whole and the sum exact.
      SplitMode.exact => splitByWeights(inr, splitInput),
      SplitMode.shares => splitByWeights(inr, splitInput),
      SplitMode.percent => splitByWeights(inr, splitInput),
    };
    final paidBy =
        _multiPay ? splitByWeights(inr, payInput) : {_payer!: inr};

    final old = widget.existing;
    final e = Expense(
      id: old?.id ?? '',
      title: _title.text.trim(),
      amountPaise: inr,
      date: DateTime(_date.year, _date.month, _date.day, 12).millisecondsSinceEpoch,
      paidBy: paidBy,
      owedBy: owedBy,
      splitMode: _mode,
      splitInput: splitInput,
      currency: _currency,
      originalAmount: _foreign ? typed : null,
      rate: _foreign ? _rateValue : null,
      note: _note.text.trim(),
      repeatMonthly: _repeat,
      recurringOf: old?.recurringOf,
      createdBy: old?.createdBy ?? '',
      createdAt: old?.createdAt ?? 0,
      updatedBy: old?.updatedBy,
      updatedAt: old?.updatedAt,
    );
    final repo = ref.read(repoProvider);
    final name = v.me?.name ?? '';
    if (old == null) {
      final id = repo.addExpense(widget.groupId, e, v.uid, name);
      // Tell the others once the expense has reached the server.
      final gid = widget.groupId;
      unawaited(FirebaseFirestore.instance
          .waitForPendingWrites()
          .then((_) => PushService.instance.expenseAdded(gid, id)));
    } else {
      repo.updateExpense(widget.groupId, e, v.uid, name);
    }
    Navigator.pop(context);
  }

  // ---------- UI ----------

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final uid = ref.watch(authStateProvider).value?.uid ?? '';
    final view = ref.watch(groupViewProvider((groupId: widget.groupId, uid: uid)));
    final v = view.value;
    if (v == null) {
      return const Scaffold(
          body: Center(child: CircularProgressIndicator(color: Brand.ink)));
    }
    _init(v);
    final people = v.members
        .where((m) => !m.left || _included.contains(m.id) || _payer == m.id)
        .toList();
    final total = _inrTotal;
    final splitInput = _splitInput(people);
    final gap = _splitGap(splitInput);
    final sym = _foreign ? '$_currency ' : '₹';

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.existing == null ? s.t('addExpense') : s.t('edit')),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
                child: Text(s.t('worksOffline').toUpperCase(), style: monoLabel())),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          InkCard(
            color: Brand.yellow.withValues(alpha: 0.25),
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(s.t('amount').toUpperCase(), style: monoLabel(color: Brand.ink)),
                    const Spacer(),
                    DropdownButton<String>(
                      value: _currency,
                      underline: const SizedBox(),
                      items: [
                        for (final c in currencies)
                          DropdownMenuItem(value: c, child: Text(c)),
                      ],
                      onChanged: (c) => c == null ? null : _setCurrency(c),
                    ),
                  ],
                ),
                TextField(
                  controller: _amount,
                  autofocus: widget.existing == null,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  style: bigNumber(size: 40),
                  decoration: InputDecoration(
                    prefixText: sym,
                    prefixStyle: bigNumber(size: 40, color: Brand.muted),
                    hintText: '0',
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    filled: false,
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
                if (_foreign) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _rate,
                          keyboardType:
                              const TextInputType.numberWithOptions(decimal: true),
                          decoration: InputDecoration(
                            labelText: s.f('rate', {'cur': _currency}),
                            suffixIcon: _loadingRate
                                ? const Padding(
                                    padding: EdgeInsets.all(12),
                                    child: SizedBox(
                                        width: 16,
                                        height: 16,
                                        child: CircularProgressIndicator(
                                            strokeWidth: 2, color: Brand.ink)),
                                  )
                                : IconButton(
                                    icon: const Icon(Icons.refresh),
                                    onPressed: () => _setCurrency(_currency)),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                          total == null
                              ? '= ₹–'
                              : s.f('inRupees', {'amt': formatPaise(total)}),
                          style: const TextStyle(fontWeight: FontWeight.w800)),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(_rateFailed ? s.t('rateFailed') : s.t('rateHint'),
                      style: TextStyle(
                          fontSize: 12,
                          color: _rateFailed ? Brand.red : Brand.muted)),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _title,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(labelText: s.t('title')),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            icon: const Icon(Icons.calendar_today_outlined, size: 18),
            label: Text(_isToday(_date)
                ? s.t('today')
                : DateFormat.yMMMd(Localizations.localeOf(context).languageCode)
                    .format(_date)),
            onPressed: _pickDate,
          ),

          SectionTitle(s.t('paidBy'),
              trailing: TextButton(
                onPressed: () => setState(() => _multiPay = !_multiPay),
                child: Text(_multiPay ? s.t('chooseOne') : s.t('severalPeople')),
              )),
          if (!_multiPay)
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final m in people.where((m) => !m.left))
                  ChoiceChip(
                    label: Text(m.uid == v.uid ? s.t('you') : m.name),
                    selected: _payer == m.id,
                    onSelected: (_) => setState(() => _payer = m.id),
                  ),
              ],
            )
          else ...[
            for (final m in people.where((m) => !m.left))
              _amountRow(m, v, _ctl(_payCtl, m.id), sym),
            _gapText(s, _payGap(_payInput(people)), money: true),
          ],

          SectionTitle(s.t('split')),
          SegmentedButton<SplitMode>(
            showSelectedIcon: false,
            segments: [
              ButtonSegment(value: SplitMode.equal, label: Text(s.t('equally'))),
              ButtonSegment(value: SplitMode.exact, label: Text(s.t('exact'))),
              ButtonSegment(value: SplitMode.shares, label: Text(s.t('shares'))),
              ButtonSegment(value: SplitMode.percent, label: const Text('%')),
            ],
            selected: {_mode},
            onSelectionChanged: (x) => setState(() => _mode = x.first),
          ),
          const SizedBox(height: 8),
          for (final m in people) _splitRow(m, v, total, sym),
          if (_mode == SplitMode.exact) _gapText(s, gap, money: true),
          if (_mode == SplitMode.percent) _gapText(s, gap, money: false),

          const SizedBox(height: 16),
          TextField(
            controller: _note,
            maxLines: 2,
            decoration: InputDecoration(labelText: s.t('note')),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(s.t('repeatMonthly'),
                style: const TextStyle(fontWeight: FontWeight.w700)),
            value: _repeat,
            onChanged: (x) => setState(() => _repeat = x),
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(_error!,
                  style: const TextStyle(
                      color: Brand.red, fontWeight: FontWeight.w700)),
            ),
          PressButton(
            label: total == null
                ? s.t('save')
                : s.f('saveAmt', {'amt': formatPaise(total)}),
            icon: Icons.check,
            onPressed: () => _save(v, people),
          ),
        ],
      ),
    );
  }

  bool _isToday(DateTime d) {
    final n = DateTime.now();
    return d.year == n.year && d.month == n.month && d.day == n.day;
  }

  Widget _gapText(S s, int gap, {required bool money}) {
    final amt = money ? formatPaise(gap.abs(), symbol: _foreign ? '$_currency ' : '₹')
        : '${plainAmount(gap.abs())}%';
    final text = gap == 0
        ? s.f('balanced', {'amt': money ? formatPaise(_typed ?? 0, symbol: _foreign ? '$_currency ' : '₹') : '100%'})
        : gap > 0
            ? s.f('leftToSplit', {'amt': amt})
            : s.f('tooMuch', {'amt': amt});
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Text(text,
          style: TextStyle(
              fontWeight: FontWeight.w800,
              color: gap == 0 ? Brand.green : Brand.red)),
    );
  }

  Widget _amountRow(Member m, GroupView v, TextEditingController c, String sym) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Avatar(m.initial,
              color: memberColors[v.colorIndexOf(m.id) % memberColors.length],
              size: 32),
          const SizedBox(width: 10),
          Expanded(
              child: Text(m.uid == v.uid ? S.of(context).t('you') : m.name,
                  style: const TextStyle(fontWeight: FontWeight.w700))),
          SizedBox(
            width: 120,
            child: TextField(
              controller: c,
              textAlign: TextAlign.end,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(prefixText: sym, isDense: true),
            ),
          ),
        ],
      ),
    );
  }

  Widget _splitRow(Member m, GroupView v, int? total, String sym) {
    final s = S.of(context);
    final name = m.uid == v.uid ? s.t('you') : m.name;
    final avatar = Avatar(m.initial,
        color: memberColors[v.colorIndexOf(m.id) % memberColors.length],
        size: 32);
    if (_mode == SplitMode.equal) {
      final on = _included.contains(m.id);
      final count = _included.length;
      return CheckboxListTile(
        contentPadding: EdgeInsets.zero,
        value: on,
        onChanged: (x) => setState(() => x == true
            ? _included.add(m.id)
            : _included.remove(m.id)),
        secondary: avatar,
        title: Text(name, style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: on && total != null && count > 0
            ? Text(formatPaise(splitEqually(total, _included.toList())[m.id] ?? 0))
            : null,
      );
    }
    final c = _ctl(_splitCtl, m.id);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          avatar,
          const SizedBox(width: 10),
          Expanded(
              child: Text(name, style: const TextStyle(fontWeight: FontWeight.w700))),
          SizedBox(
            width: 120,
            child: TextField(
              controller: c,
              textAlign: TextAlign.end,
              keyboardType: _mode == SplitMode.shares
                  ? TextInputType.number
                  : const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                isDense: true,
                prefixText: _mode == SplitMode.exact ? sym : null,
                suffixText: _mode == SplitMode.percent
                    ? '%'
                    : _mode == SplitMode.shares
                        ? '×'
                        : null,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
