import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/localization/generated/app_localizations.dart';
import '../../errors/app_error.dart';
import '../../errors/error_copy.dart';
import '../tokens.dart';
import '../typography.dart';
import 'buttons.dart';

/// The one async boundary for data-bound regions: skeleton → data | empty | error.
/// Every feature uses this instead of raw `AsyncValue.when` so the four states
/// look and behave the same everywhere.
class AsyncRegion<T> extends StatelessWidget {
  const AsyncRegion({
    super.key,
    required this.value,
    required this.builder,
    this.loading,
    this.isEmpty,
    this.empty,
    this.onRetry,
  });

  final AsyncValue<T> value;
  final Widget Function(T data) builder;
  final Widget? loading;
  final bool Function(T data)? isEmpty;
  final Widget? empty;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return value.when(
      skipLoadingOnRefresh: true,
      skipLoadingOnReload: true,
      loading: () => loading ?? const SkeletonBlock(height: 160),
      error: (error, _) => ErrorStateView(
        error: error is AppError ? error : const UnknownError(),
        onRetry: onRetry,
      ),
      data: (data) {
        if (isEmpty?.call(data) == true && empty != null) return empty!;
        return builder(data);
      },
    );
  }
}

/// Neutral placeholder matching the final region's approximate geometry.
class SkeletonBlock extends StatefulWidget {
  const SkeletonBlock({super.key, this.height = 16, this.width, this.radius = Radii.sm});

  final double height;
  final double? width;
  final Radius radius;

  @override
  State<SkeletonBlock> createState() => _SkeletonBlockState();
}

class _SkeletonBlockState extends State<SkeletonBlock> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final child = Container(
      width: widget.width,
      height: widget.height,
      decoration: BoxDecoration(color: c.surfaceSunken, borderRadius: BorderRadius.all(widget.radius)),
    );
    if (reduce) return child;
    return FadeTransition(
      opacity: Tween<double>(begin: 0.55, end: 1).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut)),
      child: child,
    );
  }
}

/// List-shaped skeleton for first loads of rows.
class SkeletonRows extends StatelessWidget {
  const SkeletonRows({super.key, this.rows = 6, this.rowHeight = 44});
  final int rows;
  final double rowHeight;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: List.generate(
        rows,
        (i) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            children: [
              const SkeletonBlock(height: 14, width: 14, radius: Radii.sm),
              const SizedBox(width: Space.md),
              Expanded(
                flex: 3,
                child: SkeletonBlock(height: 12, width: (i.isEven ? 180 : 240).toDouble()),
              ),
              const Spacer(),
              const SkeletonBlock(height: 12, width: 56),
            ],
          ),
        ),
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.title,
    this.body,
    this.action,
    this.icon,
    this.compact = false,
  });

  final String title;
  final String? body;
  final Widget? action;
  final IconData? icon;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.type;
    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: Space.xl, vertical: compact ? Space.xl : Space.xxl),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 380),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 22, color: c.textTertiary),
                const SizedBox(height: Space.md),
              ],
              Text(title, style: t.sectionTitle, textAlign: TextAlign.center),
              if (body != null) ...[
                const SizedBox(height: Space.xs),
                Text(body!, style: t.bodySecondary, textAlign: TextAlign.center),
              ],
              if (action != null) ...[
                const SizedBox(height: Space.lg),
                action!,
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class ErrorStateView extends StatelessWidget {
  const ErrorStateView({super.key, required this.error, this.onRetry, this.compact = false});

  final AppError error;
  final VoidCallback? onRetry;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    final t = context.type;
    final message = localizedErrorMessage(l10n, error);
    final code = errorCodeOf(error);

    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: Space.xl, vertical: compact ? Space.lg : Space.xxl),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.error_outline_rounded, size: 22, color: c.error),
              const SizedBox(height: Space.md),
              Text(message, style: t.body.copyWith(color: c.textPrimary), textAlign: TextAlign.center),
              const SizedBox(height: Space.xs),
              Text('Error code: $code', style: t.caption),
              if (onRetry != null) ...[
                const SizedBox(height: Space.lg),
                AppButton(
                  label: l10n.retry,
                  variant: AppButtonVariant.secondary,
                  icon: Icons.refresh_rounded,
                  onPressed: onRetry,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Full-region inline notice for "backend capability not implemented yet".
/// Never fakes data; states what is missing.
class BackendDependencyNotice extends StatelessWidget {
  const BackendDependencyNotice({super.key, required this.capability, this.detail});

  final String capability;
  final String? detail;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    final t = context.type;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(Space.xl),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(Space.md),
                decoration: BoxDecoration(
                  color: c.warningSubtle,
                  borderRadius: Radii.allMd,
                  border: Border.all(color: c.warning.withValues(alpha: 0.25)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.hourglass_empty_rounded, size: 18, color: c.warning),
                    const SizedBox(width: Space.sm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(l10n.errorBackendUnavailable, style: t.heading),
                          const SizedBox(height: Space.xs),
                          Text(
                            detail ?? 'Backend capability “$capability” is required before this screen can load real data.',
                            style: t.bodySecondary.copyWith(color: c.textPrimary),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
