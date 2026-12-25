import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'content.dart';
import 'theme.dart';

/// Text whose grammar endings are coloured and underlined by role.
class MarkedText extends StatelessWidget {
  const MarkedText(this.text, {super.key, this.style, this.hideMarks = false});
  final Marked text;
  final TextStyle? style;

  /// Shows a blank in place of each marked piece.
  final bool hideMarks;

  @override
  Widget build(BuildContext context) {
    final base = style ?? Theme.of(context).textTheme.bodyLarge!;
    return Text.rich(
      TextSpan(
        children: [
          for (final s in text.segments)
            if (s.role == null)
              TextSpan(text: s.text)
            else if (hideMarks)
              TextSpan(
                text: ' ＿＿ ',
                style: TextStyle(color: s.role!.color),
              )
            else
              TextSpan(
                text: s.text,
                style: TextStyle(
                  color: s.role!.color,
                  fontWeight: FontWeight.w700,
                  decoration: TextDecoration.underline,
                  decorationColor: s.role!.color.withValues(alpha: .45),
                  decorationThickness: 2,
                ),
              ),
        ],
      ),
      style: base,
      semanticsLabel: hideMarks
          ? text.segments.map((s) => s.role == null ? s.text : ' … ').join()
          : text.plain,
    );
  }
}

class SpeakButton extends StatelessWidget {
  const SpeakButton(this.ko, {super.key, this.large = false});
  final String ko;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final speaker = AppScope.speakerOf(context);
    if (!speaker.has(ko)) return const SizedBox.shrink();
    return IconButton(
      tooltip: 'Tinglash',
      color: Tones.primary,
      iconSize: large ? 56 : null,
      onPressed: () => speaker.say(ko),
      icon: const Icon(Icons.volume_up_outlined),
    );
  }
}

/// Korean above Uzbek, so matching endings line up by colour.
class PairBlock extends StatelessWidget {
  const PairBlock(this.pair, {super.key, this.who});
  final Example pair;
  final String? who;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Panel(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (who != null)
                  Text(who!, style: t.bodyMedium!.copyWith(color: Tones.muted)),
                MarkedText(pair.ko, style: t.titleLarge),
                const SizedBox(height: 4),
                MarkedText(pair.uz),
              ],
            ),
          ),
          SpeakButton(pair.ko.plain),
        ],
      ),
    );
  }
}

class Panel extends StatelessWidget {
  const Panel({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    margin: const EdgeInsets.only(bottom: 12),
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Tones.surface,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: Tones.line),
    ),
    child: child,
  );
}

/// Scrolling content with the main action fixed at the bottom.
class StepLayout extends StatelessWidget {
  const StepLayout({super.key, required this.children, required this.action});
  final List<Widget> children;
  final Widget action;

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 620),
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: children,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: SizedBox(width: double.infinity, child: action),
            ),
          ],
        ),
      ),
    ),
  );
}
