import 'package:flutter/material.dart';

import '../models/concept_widget_models.dart';
import '../services/concept_widget_service.dart';

/// Chrome shared by the two concept topic screens: the app bar with the EN/HI
/// toggle, the fetch (with its retry), the seen-marker and the pull-to-refresh.
///
/// Generic over the payload because a Confusion Buster and a Trap to Truth are
/// different shapes; each screen supplies its own loader and its own body.
/// Opening the screen is what marks a subtopic as seen, which is the only
/// progress these widgets record.
class ConceptTopicScaffold<T> extends StatefulWidget {
  const ConceptTopicScaffold({
    super.key,
    required this.kind,
    required this.accent,
    required this.subtopic,
    required this.loader,
    required this.builder,
  });

  final ConceptWidgetKind kind;
  final Color accent;
  final ConceptSubtopic subtopic;

  /// Fetches the full file. Returns null when it could not be reached.
  final Future<T?> Function() loader;

  /// Builds the body once the payload exists. Must return a scrollable.
  final Widget Function(
    BuildContext context,
    T payload,
    ConceptLanguage language,
  ) builder;

  @override
  State<ConceptTopicScaffold<T>> createState() => _ConceptTopicScaffoldState<T>();
}

class _ConceptTopicScaffoldState<T> extends State<ConceptTopicScaffold<T>> {
  T? _payload;
  ConceptLanguage _language = ConceptLanguage.en;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _boot();
  }

  Future<void> _boot() async {
    // Opening a subtopic is the whole of the progress model: no score, no
    // attempt history, just "this one has been read".
    await ConceptWidgetService.markSeen(widget.kind, widget.subtopic.id);
    await _load();
  }

  Future<void> _load() async {
    final language = await ConceptWidgetService.language();
    if (!mounted) return;
    setState(() {
      _language = language;
      _loading = true;
    });

    final payload = await widget.loader();
    if (!mounted) return;
    setState(() {
      _payload = payload;
      _loading = false;
    });
  }

  Future<void> _toggleLanguage() async {
    final next = _language.other;
    setState(() => _language = next);
    await ConceptWidgetService.setLanguage(next);
  }

  @override
  Widget build(BuildContext context) {
    final payload = _payload;
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        titleSpacing: 12,
        toolbarHeight: 60,
        title: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Text(
              widget.kind.label(_language),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
            ),
            Text(
              widget.subtopic.title(_language),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: Theme.of(context)
                    .colorScheme
                    .onSurface
                    .withValues(alpha: 0.62),
              ),
            ),
          ],
        ),
        actions: <Widget>[
          ConceptLanguageToggle(
            language: _language,
            accent: widget.accent,
            onTap: _toggleLanguage,
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: _loading
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  CircularProgressIndicator(strokeWidth: 2.4, color: widget.accent),
                  const SizedBox(height: 14),
                  Text(
                    _language == ConceptLanguage.hi
                        ? 'टॉपिक लोड हो रहा है…'
                        : 'Loading this topic…',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: Theme.of(context)
                          .colorScheme
                          .onSurface
                          .withValues(alpha: 0.6),
                    ),
                  ),
                ],
              ),
            )
          : payload == null
              ? _FetchError(accent: widget.accent, onRetry: _load)
              : RefreshIndicator(
                  color: widget.accent,
                  onRefresh: () async {
                    ConceptWidgetService.clearMemoryCache();
                    await _load();
                  },
                  child: widget.builder(context, payload, _language),
                ),
    );
  }
}

class _FetchError extends StatelessWidget {
  const _FetchError({required this.accent, required this.onRetry});

  final Color accent;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(30),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(Icons.cloud_off_rounded, size: 38, color: accent.withValues(alpha: 0.6)),
            const SizedBox(height: 12),
            Text(
              'This topic could not be downloaded. Check your connection and try again — once it loads, it stays on this device for a week.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                height: 1.5,
                color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.72),
              ),
            ),
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: onRetry,
              style: FilledButton.styleFrom(
                backgroundColor: accent,
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              ),
              icon: const Icon(Icons.refresh_rounded, size: 17),
              label: const Text('Try again'),
            ),
          ],
        ),
      ),
    );
  }
}

/// The EN | हिं switch. It changes titles, questions and options only, because
/// the teaching prose in these two folders is English-only in the source data.
class ConceptLanguageToggle extends StatelessWidget {
  const ConceptLanguageToggle({
    super.key,
    required this.language,
    required this.accent,
    required this.onTap,
  });

  final ConceptLanguage language;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isHi = language == ConceptLanguage.hi;
    return Center(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: accent.withValues(alpha: 0.45), width: 1.2),
            color: accent.withValues(alpha: isHi ? 0.16 : 0.06),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                'EN',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: isHi ? FontWeight.w600 : FontWeight.w900,
                  color: isHi
                      ? Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5)
                      : accent,
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 5),
                child: Container(
                  width: 1,
                  height: 11,
                  color: accent.withValues(alpha: 0.35),
                ),
              ),
              Text(
                'हिं',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: isHi ? FontWeight.w900 : FontWeight.w600,
                  color: isHi
                      ? accent
                      : Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A section label with the accent bar, so the five or six blocks inside a
/// topic read as distinct steps rather than one long wall of text.
class ConceptSectionTitle extends StatelessWidget {
  const ConceptSectionTitle({
    super.key,
    required this.title,
    required this.accent,
    this.icon,
    this.trailing,
  });

  final String title;
  final Color accent;
  final IconData? icon;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 20, 2, 10),
      child: Row(
        children: <Widget>[
          Container(width: 3.5, height: 16, decoration: BoxDecoration(
            color: accent,
            borderRadius: BorderRadius.circular(2),
          )),
          const SizedBox(width: 9),
          if (icon != null) ...<Widget>[
            Icon(icon, size: 15, color: accent),
            const SizedBox(width: 6),
          ],
          Expanded(
            child: Text(
              title,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w900,
                letterSpacing: 0.5,
                color: accent,
              ),
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

/// Small pill used for the breadcrumb and the exam tags.
class ConceptPill extends StatelessWidget {
  const ConceptPill({
    super.key,
    required this.label,
    required this.accent,
    this.icon,
    this.filled = false,
  });

  final String label;
  final Color accent;
  final IconData? icon;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: filled ? accent : accent.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (icon != null) ...<Widget>[
            Icon(
              icon,
              size: 12,
              color: filled ? Colors.white : accent,
            ),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.3,
              color: filled ? Colors.white : accent,
            ),
          ),
        ],
      ),
    );
  }
}

/// The shared card shell: one rounded surface with a hairline border that works
/// in both themes.
class ConceptCard extends StatelessWidget {
  const ConceptCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(15),
    this.margin = const EdgeInsets.only(bottom: 11),
    this.borderColor,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry margin;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      margin: margin,
      padding: padding,
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1B1B22) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: borderColor ??
              (isDark
                  ? Colors.white.withValues(alpha: 0.10)
                  : const Color(0xFFE9E5F2)),
        ),
      ),
      child: child,
    );
  }
}

/// The finish line of a topic: shown the moment the last question of the
/// widget has been revealed.
///
/// These widgets are not tests, so mastery means "finished end to end", not
/// "scored above a line" — the tally is here for satisfaction, not as a gate.
/// The card closes the loop three ways: it stamps the topic, hands over one
/// line worth keeping, and points at tomorrow's locked topic so finishing
/// today is what creates tomorrow's curiosity.
class ConceptMasteryCard extends StatelessWidget {
  const ConceptMasteryCard({
    super.key,
    required this.language,
    required this.accent,
    required this.correct,
    required this.total,
    required this.recap,
    required this.note,
    required this.nextLine,
    required this.streakDays,
    required this.onReplay,
  });

  final ConceptLanguage language;
  final Color accent;
  final int correct;
  final int total;

  /// The one line to walk away with: the anchor for a Confusion Buster, a
  /// golden rule for a Trap to Truth.
  final String recap;
  final String note;
  final String nextLine;

  /// Days the student has shown up and finished something. Zero hides the
  /// line entirely - a streak of one is not worth a fanfare.
  final int streakDays;
  final VoidCallback onReplay;

  @override
  Widget build(BuildContext context) {
    final isHi = language == ConceptLanguage.hi;
    final deep = Color.alphaBlend(Colors.black.withValues(alpha: 0.34), accent);
    return Container(
      margin: const EdgeInsets.only(top: 6, bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[accent, deep],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: accent.withValues(alpha: 0.30),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 38,
                height: 38,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.emoji_events_rounded,
                  size: 20,
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      isHi ? 'टॉपिक मास्टर!' : 'TOPIC MASTERED',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.4,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      isHi
                          ? 'सारे $total सवाल निपट गए'
                          : 'All $total questions cleared',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: Colors.white.withValues(alpha: 0.88),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '$correct / $total',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                    color: correct == total ? const Color(0xFF15803D) : deep,
                  ),
                ),
              ),
            ],
          ),
          if (correct == total && total > 0) ...<Widget>[
            const SizedBox(height: 10),
            Text(
              isHi ? 'बिना फँसे — पूरा साफ़!' : 'Not one trap sprang — clean sweep!',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: Colors.white.withValues(alpha: 0.95),
              ),
            ),
          ],
          if (recap.isNotEmpty) ...<Widget>[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(11),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(13),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    isHi ? 'साथ ले जाने वाली लाइन' : 'THE LINE TO KEEP',
                    style: TextStyle(
                      fontSize: 8.5,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.7,
                      color: Colors.white.withValues(alpha: 0.85),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    recap,
                    style: TextStyle(
                      fontSize: 12.5,
                      height: 1.46,
                      fontWeight: FontWeight.w700,
                      color: Colors.white.withValues(alpha: 0.98),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (streakDays > 0) ...<Widget>[
            const SizedBox(height: 10),
            Row(
              children: <Widget>[
                const Icon(Icons.local_fire_department_rounded,
                    size: 15, color: Colors.white),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    isHi
                        ? '$streakDays din ki streak — ruk nahi hai, sirf badhi hai'
                        : '$streakDays-day streak — it never drops, it only grows',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      color: Colors.white.withValues(alpha: 0.95),
                    ),
                  ),
                ),
              ],
            ),
          ],
          if (note.isNotEmpty) ...<Widget>[
            const SizedBox(height: 10),
            Row(
              children: <Widget>[
                Icon(Icons.verified_rounded, size: 14, color: Colors.white),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    note,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: Colors.white.withValues(alpha: 0.92),
                    ),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              Expanded(
                child: Material(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: onReplay,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: <Widget>[
                          Icon(
                            Icons.refresh_rounded,
                            size: 14,
                            color: deep,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            isHi ? 'दोबारा खेलो' : 'Play it again',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w900,
                              color: deep,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: <Widget>[
              Icon(Icons.lock_rounded, size: 12, color: Colors.white.withValues(alpha: 0.85)),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  nextLine,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: Colors.white.withValues(alpha: 0.85),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
