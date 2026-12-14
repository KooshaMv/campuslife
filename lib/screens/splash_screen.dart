import 'package:material_ui/material_ui.dart';

import '../core/theme.dart';
import '../widgets/common.dart';

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.c;
    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          const SizedBox(height: 40),
          Text('CampusLife v1.0', style: ts(context, 11, w: FontWeight.w500, color: p.mute)),
          const Spacer(),
          const AppLogo(size: 148),
          const SizedBox(height: 20),
          Text('کمپس‌لایف', style: ts(context, 28, w: FontWeight.w700)),
          Text('CampusLife', style: ts(context, 13, w: FontWeight.w700, color: p.primary)),
          const Spacer(),
          SizedBox(
            width: 180,
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: const Duration(milliseconds: 1500),
              builder: (_, v, _) => ProgressLine(v),
            ),
          ),
          const SizedBox(height: 10),
          Text(context.tr('در حال بارگذاری...', 'Loading...'), style: ts(context, 12, color: p.mute)),
          const SizedBox(height: 48),
        ]),
      ),
    );
  }
}

/// The CampusLife logo on a rounded white tile (as in the splash and lock designs).
class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.size = 120});
  final double size;

  @override
  Widget build(BuildContext context) {
    final p = context.c;
    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(size * .12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(size * .24),
        border: Border.all(color: p.outline),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .06), blurRadius: 24, offset: const Offset(0, 8))],
      ),
      child: ClipRRect(borderRadius: BorderRadius.circular(size * .14), child: Image.asset('assets/images/logo.png', fit: BoxFit.contain)),
    );
  }
}
