import 'dart:io' show Platform;
import 'dart:ui' as ui;

import 'package:android_intent_plus/android_intent.dart';
import 'package:android_intent_plus/flag.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/money.dart';
import '../core/theme.dart';
import '../data/models.dart';
import '../data/providers.dart';
import '../l10n/strings.dart';
import '../widgets/common.dart';

/// A UPI app we can open. Since NPCI stopped person-to-person payment
/// links in 2024, we only open the app; the person pastes the UPI ID and
/// amount they copied here.
class UpiApp {
  const UpiApp(this.name, this.androidPackage, this.iosScheme);
  final String name;
  final String androidPackage;
  final String iosScheme;
}

const upiApps = [
  UpiApp('GPay', 'com.google.android.apps.nbu.paisa.user', 'gpay://'),
  UpiApp('PhonePe', 'com.phonepe.app', 'phonepe://'),
  UpiApp('Paytm', 'net.one97.paytm', 'paytmmp://'),
  UpiApp('BHIM', 'in.org.npci.upiapp', 'bhim://'),
];

Future<bool> openUpiApp(UpiApp app) async {
  try {
    if (Platform.isAndroid) {
      final intent = AndroidIntent(
        action: 'android.intent.action.MAIN',
        category: 'android.intent.category.LAUNCHER',
        package: app.androidPackage,
        flags: [Flag.FLAG_ACTIVITY_NEW_TASK],
      );
      if (await intent.canResolveActivity() != true) return false;
      await intent.launch();
      return true;
    }
    final uri = Uri.parse(app.iosScheme);
    if (!await canLaunchUrl(uri)) return false;
    return await launchUrl(uri, mode: LaunchMode.externalApplication);
  } catch (_) {
    return false;
  }
}

/// A white PNG of the QR, so the payer can pick it from their gallery in a
/// UPI app ("scan from photo") or send it to the phone they pay from.
Future<Uint8List?> upiQrPng(String data) async {
  const side = 720.0, pad = 60.0;
  final painter = QrPainter(
    data: data,
    version: QrVersions.auto,
    gapless: true,
    eyeStyle: const QrEyeStyle(eyeShape: QrEyeShape.square, color: Brand.ink),
    dataModuleStyle: const QrDataModuleStyle(
        dataModuleShape: QrDataModuleShape.square, color: Brand.ink),
  );
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  canvas.drawRect(const Rect.fromLTWH(0, 0, side, side),
      Paint()..color = const Color(0xFFFFFFFF));
  canvas.translate(pad, pad);
  painter.paint(canvas, const Size(side - 2 * pad, side - 2 * pad));
  final image =
      await recorder.endRecording().toImage(side.toInt(), side.toInt());
  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  return bytes?.buffer.asUint8List();
}

class SettleUpScreen extends ConsumerStatefulWidget {
  const SettleUpScreen({
    super.key,
    required this.groupId,
    required this.toMember,
    required this.amountPaise,
  });
  final String groupId;
  final String toMember;
  final int amountPaise;

  @override
  ConsumerState<SettleUpScreen> createState() => _SettleUpScreenState();
}

class _SettleUpScreenState extends ConsumerState<SettleUpScreen> {
  String? _claimId;
  SettlementMethod? _method;

  void _copy(String text) {
    Clipboard.setData(ClipboardData(text: text));
    showInfo(context, S.of(context).t('copied'));
  }

  void _claim(GroupView v, Member payee, SettlementMethod method) {
    final me = v.me;
    if (me == null) return;
    final id = ref.read(repoProvider).claimPayment(
          groupId: widget.groupId,
          fromMember: me.id,
          toMember: payee.id,
          amountPaise: widget.amountPaise,
          method: method,
          uid: v.uid,
          byName: me.name,
          toName: payee.name,
        );
    HapticFeedback.mediumImpact();
    setState(() {
      _claimId = id;
      _method = method;
    });
  }

  void _undo(GroupView v) {
    Settlement? claim;
    for (final x in v.settlements) {
      if (x.id == _claimId) claim = x;
    }
    if (claim != null && v.me != null) {
      ref.read(repoProvider).resolvePayment(
          widget.groupId, claim, SettlementStatus.cancelled, v.uid, v.me!.name);
    }
    setState(() {
      _claimId = null;
      _method = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final uid = ref.watch(authStateProvider).value?.uid ?? '';
    final v = ref.watch(groupViewProvider((groupId: widget.groupId, uid: uid))).value;
    final payee = v?.member(widget.toMember);
    if (v == null || payee == null) {
      return const Scaffold(
          body: Center(child: CircularProgressIndicator(color: Brand.ink)));
    }
    final amt = formatPaise(widget.amountPaise);
    final upi = payee.upiId?.trim() ?? '';
    final claimed = _claimId != null;

    return Scaffold(
      appBar: AppBar(title: Text(s.t('settleUp'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
        children: [
          InkCard(
            color: Brand.yellow.withValues(alpha: 0.3),
            shadow: true,
            padding: EdgeInsets.zero,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Stack(
                children: [
                  const Positioned.fill(child: Guilloche(color: Brand.yellow)),
                  Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(s.f('youPay', {'name': payee.name}).toUpperCase(),
                            style: monoLabel(color: Brand.ink)),
                        const SizedBox(height: 4),
                        Text(amt, style: bigNumber()),
                      ],
                    ),
                  ),
                  Positioned(
                    right: 12,
                    top: 8,
                    child: StampIn(
                      show: claimed,
                      child: RubberSeal(
                        ring: '${_method == SettlementMethod.cash ? s.t('byCash') : s.t('byUpi')} · SPLITYAAR · ',
                        center: s.t('paidQ'),
                        size: 96,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          if (claimed) ..._claimedView(s, v, payee) else if (upi.isEmpty)
            ..._noUpiView(s, v, payee)
          else
            ..._payView(s, v, payee, upi),
        ],
      ),
    );
  }

  Future<void> _shareQr(S s, Member payee, String qr) async {
    final png = await upiQrPng(qr);
    if (png == null) return;
    await SharePlus.instance.share(ShareParams(
      files: [XFile.fromData(png, mimeType: 'image/png')],
      fileNameOverrides: ['splityaar-upi-qr.png'],
      text: s.f('qrShareText',
          {'name': payee.name, 'amt': formatPaise(widget.amountPaise)}),
    ));
  }

  Widget _qrCard(S s, Member payee, String upi) {
    final qr = upiQrPayload(
        upiId: upi, name: payee.name, amountPaise: widget.amountPaise);
    return InkCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        children: [
          Text(s.t('scanToPay').toUpperCase(), style: monoLabel()),
          const SizedBox(height: 8),
          Container(
            color: const Color(0xFFFFFFFF),
            padding: const EdgeInsets.all(10),
            child: QrImageView(
              data: qr,
              size: 200,
              gapless: true,
              semanticsLabel: s.f('qrSemantics', {'name': payee.name}),
              eyeStyle: const QrEyeStyle(
                  eyeShape: QrEyeShape.square, color: Brand.ink),
              dataModuleStyle: const QrDataModuleStyle(
                  dataModuleShape: QrDataModuleShape.square, color: Brand.ink),
            ),
          ),
          const SizedBox(height: 8),
          Text(s.t('qrHelp'),
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12, color: Brand.muted)),
          TextButton.icon(
            onPressed: () => _shareQr(s, payee, qr),
            icon: const Icon(Icons.ios_share, size: 18),
            label: Text(s.t('shareQr')),
          ),
        ],
      ),
    );
  }

  List<Widget> _payView(S s, GroupView v, Member payee, String upi) => [
        _qrCard(s, payee, upi),
        const SizedBox(height: 16),
        Text(s.t('orCopy').toUpperCase(), style: monoLabel()),
        const SizedBox(height: 6),
        Text('1', style: monoLabel()),
        InkCard(
          padding: const EdgeInsets.fromLTRB(14, 8, 6, 8),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(s.f('upiIdOf', {'name': payee.name}).toUpperCase(),
                        style: monoLabel()),
                    SelectableText(upi,
                        style: const TextStyle(
                            fontSize: 17, fontWeight: FontWeight.w800)),
                  ],
                ),
              ),
              TextButton.icon(
                  onPressed: () => _copy(upi),
                  icon: const Icon(Icons.copy, size: 18),
                  label: Text(s.t('copy'))),
            ],
          ),
        ),
        const SizedBox(height: 8),
        InkCard(
          padding: const EdgeInsets.fromLTRB(14, 8, 6, 8),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(s.t('amount').toUpperCase(), style: monoLabel()),
                    Text(plainAmount(widget.amountPaise),
                        style: const TextStyle(
                            fontSize: 17, fontWeight: FontWeight.w800)),
                  ],
                ),
              ),
              TextButton.icon(
                  onPressed: () => _copy(plainAmount(widget.amountPaise)),
                  icon: const Icon(Icons.copy, size: 18),
                  label: Text(s.t('copy'))),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Text('2  ${s.t('openUpiApp')}'.toUpperCase(), style: monoLabel()),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final app in upiApps)
              OutlinedButton(
                onPressed: () async {
                  _copy(upi);
                  final ok = await openUpiApp(app);
                  if (!ok && mounted) showInfo(context, s.t('error'));
                },
                child: Text(app.name),
              ),
          ],
        ),
        const SizedBox(height: 8),
        Text(s.t('upiExplain'),
            style: const TextStyle(fontSize: 12, color: Brand.muted)),
        const SizedBox(height: 20),
        Text('3', style: monoLabel()),
        const SizedBox(height: 4),
        PressButton(
          label: s.f('iPaid', {'amt': formatPaise(widget.amountPaise)}),
          icon: Icons.check,
          onPressed: () => _claim(v, payee, SettlementMethod.upi),
        ),
        const SizedBox(height: 8),
        Center(
          child: TextButton(
            onPressed: () => _claim(v, payee, SettlementMethod.cash),
            child: Text(s.t('paidCash')),
          ),
        ),
      ];

  List<Widget> _noUpiView(S s, GroupView v, Member payee) => [
        InkCard(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(s.f('noUpiTitle', {'name': payee.name}),
                  style: const TextStyle(
                      fontSize: 17, fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              Text(s.t('noUpiBody')),
            ],
          ),
        ),
        const SizedBox(height: 16),
        PressButton(
          label: s.t('askForUpi'),
          icon: Icons.chat_outlined,
          color: Brand.card,
          onPressed: () => SharePlus.instance.share(ShareParams(
              text: s.f('askUpiText',
                  {'name': payee.name, 'group': v.group.name}))),
        ),
        const SizedBox(height: 8),
        Center(
          child: TextButton(
            onPressed: () => _claim(v, payee, SettlementMethod.cash),
            child: Text(s.t('paidCash')),
          ),
        ),
      ];

  List<Widget> _claimedView(S s, GroupView v, Member payee) => [
        Text(
          _method == SettlementMethod.cash ? s.t('claimedCash') : s.t('claimedUpi'),
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 6),
        Text(s.f('clearsWhen', {'name': payee.name})),
        const SizedBox(height: 24),
        PressButton(
          label: s.t('done'),
          onPressed: () => Navigator.pop(context),
        ),
        const SizedBox(height: 8),
        Center(
          child: TextButton(
            onPressed: () => _undo(v),
            child: Text(s.t('undoNotPaid')),
          ),
        ),
      ];
}
