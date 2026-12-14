import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_auth/local_auth.dart';

import '../core/format.dart';
import '../core/theme.dart';
import '../data/settings.dart';
import '../widgets/common.dart';
import 'splash_screen.dart';

/// 4-digit PIN pad with optional fingerprint (design: SCR_Sup_06_LockScreen).
class LockScreen extends ConsumerStatefulWidget {
  const LockScreen({super.key});
  @override
  ConsumerState<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends ConsumerState<LockScreen> with SingleTickerProviderStateMixin {
  String pin = '';
  bool error = false;
  late final AnimationController shake = AnimationController(vsync: this, duration: const Duration(milliseconds: 400));

  @override
  void initState() {
    super.initState();
    if (ref.read(settingsProvider).biometric) WidgetsBinding.instance.addPostFrameCallback((_) => _bio());
  }

  @override
  void dispose() {
    shake.dispose();
    super.dispose();
  }

  Future<void> _bio() async {
    try {
      final auth = LocalAuthentication();
      if (!await auth.isDeviceSupported()) {
        if (mounted) toast(context, context.tr('این دستگاه اثر انگشت ندارد', 'Biometrics not available'));
        return;
      }
      final ok = await auth.authenticate(localizedReason: mounted ? context.tr('ورود به کمپس‌لایف', 'Unlock CampusLife') : 'Unlock');
      if (ok) ref.read(unlockedProvider.notifier).unlock();
    } catch (_) {
      if (mounted) toast(context, context.tr('تأیید اثر انگشت انجام نشد', 'Biometric check failed'));
    }
  }

  void _tap(String d) {
    if (pin.length >= 4) return;
    HapticFeedback.selectionClick();
    setState(() {
      pin += d;
      error = false;
    });
    if (pin.length == 4) {
      if (ref.read(settingsProvider.notifier).checkPin(pin)) {
        ref.read(unlockedProvider.notifier).unlock();
      } else {
        HapticFeedback.heavyImpact();
        shake.forward(from: 0);
        Future.delayed(const Duration(milliseconds: 400), () => setState(() {
              pin = '';
              error = true;
            }));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.c;
    final bio = ref.watch(settingsProvider).biometric;
    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(builder: (context, box) {
          final key = (box.maxWidth - 120) / 3 > 72 ? 68.0 : 60.0;
          return SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: box.maxHeight),
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                const SizedBox(height: 24),
                const AppLogo(size: 76),
                const SizedBox(height: 16),
                Text(context.tr('ورود به کمپس‌لایف', 'Unlock CampusLife'), style: ts(context, 20, w: FontWeight.w700)),
                const SizedBox(height: 4),
                Text(error ? context.tr('رمز اشتباه است، دوباره تلاش کنید', 'Wrong PIN, try again') : context.tr('رمز ۴ رقمی خود را وارد کنید', 'Enter your 4-digit PIN'),
                    style: ts(context, 12, color: error ? p.overdue : p.mute)),
                const SizedBox(height: 22),
                AnimatedBuilder(
                  animation: shake,
                  builder: (_, child) => Transform.translate(offset: Offset(12 * (1 - shake.value) * (shake.value * 20).remainder(2) - 6 * (1 - shake.value), 0), child: child),
                  child: Directionality(
                    textDirection: TextDirection.ltr,
                    child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      for (var i = 0; i < 4; i++)
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 150),
                          width: 16, height: 16, margin: const EdgeInsets.symmetric(horizontal: 9),
                          decoration: BoxDecoration(
                            color: i < pin.length ? (error ? p.overdue : p.primary) : Colors.transparent,
                            shape: BoxShape.circle,
                            border: Border.all(color: i < pin.length ? p.primary : p.outline, width: 1.5),
                          ),
                        ),
                    ]),
                  ),
                ),
                const SizedBox(height: 28),
                Directionality(
                  textDirection: TextDirection.ltr,
                  child: Column(children: [
                    for (final row in const [['1', '2', '3'], ['4', '5', '6'], ['7', '8', '9']])
                      Padding(padding: const EdgeInsets.only(bottom: 14), child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [for (final d in row) _key(context, key, label: d)])),
                    Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      bio ? _key(context, key, icon: Icons.fingerprint_rounded, onTap: _bio, tinted: true) : SizedBox(width: key + 32),
                      _key(context, key, label: '0'),
                      _key(context, key, icon: Icons.backspace_outlined, plain: true, onTap: () => setState(() => pin = pin.isEmpty ? '' : pin.substring(0, pin.length - 1))),
                    ]),
                  ]),
                ),
                if (bio) ...[
                  const SizedBox(height: 22),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 40),
                    child: OutlinedButton.icon(
                      onPressed: _bio,
                      style: OutlinedButton.styleFrom(backgroundColor: p.primaryContainer, foregroundColor: p.primary, side: BorderSide(color: p.primary.withValues(alpha: .3)), shape: const StadiumBorder()),
                      icon: const Icon(Icons.fingerprint_rounded),
                      label: Text(context.tr('ورود با اثر انگشت', 'Use fingerprint')),
                    ),
                  ),
                ],
                const SizedBox(height: 24),
              ]),
            ),
          );
        }),
      ),
    );
  }

  Widget _key(BuildContext context, double size, {String? label, IconData? icon, VoidCallback? onTap, bool tinted = false, bool plain = false}) {
    final p = context.c;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Material(
        color: plain ? Colors.transparent : (tinted ? p.primaryContainer : p.surface),
        shape: CircleBorder(side: BorderSide(color: plain ? Colors.transparent : p.outline)),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap ?? () => _tap(label!),
          child: SizedBox(
            width: size, height: size,
            child: Center(child: label != null ? Text(context.n(label), style: ts(context, 22, w: FontWeight.w700)) : Icon(icon, color: tinted ? p.primary : p.mute, size: 26)),
          ),
        ),
      ),
    );
  }
}
