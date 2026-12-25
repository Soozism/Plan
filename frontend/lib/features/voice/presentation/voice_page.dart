import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/localization/generated/app_localizations.dart';
import '../../../core/design_system/components/async_region.dart';
import '../../../core/design_system/components/buttons.dart';
import '../../../core/design_system/components/fields.dart';
import '../../../core/design_system/components/surfaces.dart';
import '../../../core/design_system/tokens.dart';
import '../../../core/design_system/typography.dart';
import '../../../core/errors/app_error.dart';
import '../../../core/errors/error_copy.dart';
import '../../../core/utils/jalali.dart';
import '../../notes/data/notes_repository.dart';
import '../../notes/domain/note.dart';
import '../../notes/presentation/notes_controller.dart';
import '../../phase5/presentation/phase5_widgets.dart';
import '../../planner/domain/planner_task.dart';
import '../../planner/presentation/tasks_controller.dart';
import '../../relations/domain/relations.dart';
import '../data/voice_repository.dart';
import '../domain/voice.dart';

/// BR-09: upload audio for transcription, poll its honest status, and
/// interpret a command (typed, pasted, or the finished transcript).
class VoicePage extends ConsumerStatefulWidget {
  const VoicePage({super.key});
  @override
  ConsumerState<VoicePage> createState() => _VoicePageState();
}

class _VoicePageState extends ConsumerState<VoicePage> {
  final _command = TextEditingController();
  Transcription? _transcription;
  InterpretedCommand? _interpreted;
  EntityRef? _linkedEntity;
  bool _uploading = false;
  bool _refreshing = false;
  bool _interpreting = false;
  bool _confirming = false;
  String? _error;

  @override
  void dispose() {
    _command.dispose();
    super.dispose();
  }

  void _showError(AppError error) {
    final l10n = AppLocalizations.of(context);
    setState(() => _error = localizedErrorMessage(l10n, error));
  }

  Future<void> _upload() async {
    final picked = await FilePicker.pickFile(type: FileType.audio);
    if (picked == null || !mounted) return;
    setState(() {
      _uploading = true;
      _error = null;
    });
    try {
      final bytes = await picked.readAsBytes();
      final res = await ref.read(voiceRepositoryProvider).uploadTranscription(
            bytes: bytes,
            fileName: picked.name,
          );
      if (!mounted) return;
      if (res.errorOrNull != null) {
        _showError(res.errorOrNull!);
      } else {
        setState(() => _transcription = res.dataOrNull);
        final t = res.dataOrNull;
        if (t != null && t.text.trim().isNotEmpty) _command.text = t.text;
      }
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  Future<void> _refreshStatus() async {
    final current = _transcription;
    if (current == null) return;
    setState(() {
      _refreshing = true;
      _error = null;
    });
    try {
      final res =
          await ref.read(voiceRepositoryProvider).transcription(current.id);
      if (!mounted) return;
      if (res.errorOrNull != null) {
        _showError(res.errorOrNull!);
      } else {
        setState(() => _transcription = res.dataOrNull);
        final t = res.dataOrNull;
        if (t != null &&
            t.text.trim().isNotEmpty &&
            _command.text.trim().isEmpty) {
          _command.text = t.text;
        }
      }
    } finally {
      if (mounted) setState(() => _refreshing = false);
    }
  }

  Future<void> _interpret() async {
    final text = _command.text.trim();
    if (text.isEmpty) return;
    setState(() {
      _interpreting = true;
      _error = null;
    });
    try {
      final res = await ref.read(voiceRepositoryProvider).interpret(text);
      if (!mounted) return;
      if (res.errorOrNull != null) {
        _showError(res.errorOrNull!);
      } else {
        setState(() => _interpreted = res.dataOrNull);
      }
    } finally {
      if (mounted) setState(() => _interpreting = false);
    }
  }

  /// Interpret is preview-only server-side; confirming creates the
  /// task/note/reminder-task from the parsed entities.
  Future<void> _confirm() async {
    final interpreted = _interpreted;
    if (interpreted == null || _confirming) return;
    final title = (interpreted.entities['title'] ?? '').toString().trim();
    if (title.isEmpty) return;
    setState(() {
      _confirming = true;
      _error = null;
    });
    try {
      AppError? error;
      EntityRef? created;
      // Server confirm creates + links; fallback creates through the
      // owning module and links the transcription best-effort.
      final confirmRes = await ref.read(voiceRepositoryProvider).confirm(
            text: _command.text,
            interpreted: interpreted,
            transcriptionId: _transcription?.id,
          );
      if (confirmRes.errorOrNull == null &&
          confirmRes.dataOrNull?.entity != null) {
        created = confirmRes.dataOrNull!.entity;
      } else if (interpreted.intent == 'create_note') {
        final content = (interpreted.entities['content'] ?? title).toString();
        final res = await ref
            .read(notesRepositoryProvider)
            .createNote(NoteDraft(title: title, body: content));
        error = res.errorOrNull;
        if (error == null) {
          created =
              EntityRef(type: 'note', id: res.dataOrNull!.id, title: title);
          await ref.read(notesControllerProvider.notifier).refresh();
        }
      } else {
        final dueRaw = interpreted.entities['due_date']?.toString();
        final due = dueRaw == null ? null : DateTime.tryParse(dueRaw);
        final priority =
            TaskPriority.fromWire(interpreted.entities['priority']?.toString());
        final res = await ref.read(plannerRepositoryProvider).createTask(
              TaskDraft(
                title: title,
                priority: priority,
                dueDate: interpreted.intent == 'create_reminder' && due == null
                    ? DateTime.now().add(const Duration(hours: 1))
                    : due,
              ),
            );
        error = res.errorOrNull;
        if (error == null) {
          created =
              EntityRef(type: 'task', id: res.dataOrNull!.id, title: title);
          await ref.read(tasksControllerProvider.notifier).refresh();
        }
      }
      if (error == null && created != null && _transcription != null) {
        await ref.read(voiceRepositoryProvider).linkTranscription(
              _transcription!.id,
              entityType: created.type,
              entityId: created.id,
            );
        ref.invalidate(transcriptionsProvider);
      }
      if (!mounted) return;
      if (error != null) {
        _showError(error);
      } else {
        final l10n = AppLocalizations.of(context);
        setState(() {
          _interpreted = null;
          _linkedEntity = created;
        });
        _command.clear();
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          SnackBar(content: Text(l10n.p5VoiceConfirmDone(title))),
        );
      }
    } finally {
      if (mounted) setState(() => _confirming = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final t = context.type;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final transcription = _transcription;
    final interpreted = _interpreted;
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PageHeader(title: l10n.navVoice, subtitle: l10n.voiceSubtitle),
          const SizedBox(height: Space.lg),
          if (_error != null) ...[
            AppNotice(message: _error!, tone: BadgeTone.error),
            const SizedBox(height: Space.md),
          ],
          AppPanel(
            title: l10n.voiceTranscriptionTitle,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(l10n.voicePickAudio, style: t.bodySecondary),
                const SizedBox(height: Space.md),
                Wrap(
                  spacing: Space.sm,
                  runSpacing: Space.sm,
                  children: [
                    AppButton(
                      label: l10n.voiceUploadAudio,
                      icon: Icons.upload_file_rounded,
                      loading: _uploading,
                      onPressed: _uploading ? null : _upload,
                    ),
                    if (transcription != null && !transcription.isTerminal)
                      AppButton(
                        label: l10n.voiceRefreshStatus,
                        icon: Icons.refresh_rounded,
                        variant: AppButtonVariant.secondary,
                        loading: _refreshing,
                        onPressed: _refreshing ? null : _refreshStatus,
                      ),
                  ],
                ),
                const SizedBox(height: Space.md),
                if (transcription == null)
                  EmptyState(
                    compact: true,
                    icon: Icons.mic_none_outlined,
                    title: l10n.voiceNoTranscription,
                  )
                else ...[
                  Wrap(
                    spacing: Space.sm,
                    runSpacing: Space.xs,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      AppBadge(
                        label:
                            '${l10n.voiceStatusLabel}: ${transcription.status}',
                        tone: transcription.isFailed
                            ? BadgeTone.error
                            : transcription.isTerminal
                                ? BadgeTone.success
                                : BadgeTone.warning,
                        dot: true,
                      ),
                      if (transcription.language != null)
                        AppBadge(label: transcription.language!),
                      if (transcription.createdAt != null)
                        Text(
                            formatAppDateTime(transcription.createdAt!, locale),
                            style: t.caption),
                    ],
                  ),
                  if (transcription.statusReason != null) ...[
                    const SizedBox(height: Space.sm),
                    Text(transcription.statusReason!, style: t.bodySecondary),
                  ],
                  if (transcription.error != null) ...[
                    const SizedBox(height: Space.sm),
                    Text(transcription.error!, style: t.bodySecondary),
                  ],
                  if (!transcription.isTerminal) ...[
                    const SizedBox(height: Space.sm),
                    AppNotice(
                      message: l10n.p5VoicePendingStt,
                      tone: BadgeTone.warning,
                    ),
                  ],
                  if (transcription.linkedEntity != null) ...[
                    const SizedBox(height: Space.sm),
                    Text(
                      l10n.p5VoiceLinked(
                        transcription.linkedEntity!.type,
                        transcription.linkedEntity!.title,
                      ),
                      style: t.bodySecondary,
                    ),
                    const SizedBox(height: Space.xs),
                    CitationChips(citations: [transcription.linkedEntity!]),
                  ],
                  if (transcription.text.trim().isNotEmpty) ...[
                    const SizedBox(height: Space.md),
                    Text(l10n.voiceTranscriptLabel, style: t.label),
                    const SizedBox(height: Space.xs),
                    SelectableText(transcription.text, style: t.body),
                  ],
                ],
              ],
            ),
          ),
          const SizedBox(height: Space.lg),
          AppPanel(
            title: l10n.voiceInterpretTitle,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppTextField(
                  label: l10n.voiceCommandLabel,
                  controller: _command,
                  hint: l10n.voiceCommandHint,
                  maxLines: 3,
                  onSubmitted: (_) => _interpret(),
                ),
                const SizedBox(height: Space.md),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: AppButton(
                    label: l10n.voiceInterpret,
                    icon: Icons.fact_check_outlined,
                    loading: _interpreting,
                    onPressed: _interpreting ? null : _interpret,
                  ),
                ),
                if (interpreted != null) ...[
                  const SizedBox(height: Space.lg),
                  if (interpreted.intent.isNotEmpty)
                    Text('${l10n.voiceIntent}: ${interpreted.intent}',
                        style: t.heading),
                  if (interpreted.confidence != null)
                    Text(
                      '${l10n.voiceConfidence}: ${(interpreted.confidence! * 100).toStringAsFixed(0)}%',
                      style: t.bodySecondary,
                    ),
                  if (interpreted.status != null)
                    Text('${l10n.voiceStatusLabel}: ${interpreted.status}',
                        style: t.bodySecondary),
                  if (interpreted.action != null)
                    Text('${l10n.voiceCommandLabel}: ${interpreted.action}',
                        style: t.bodySecondary),
                  if (interpreted.message.isNotEmpty)
                    Text(interpreted.message, style: t.bodySecondary),
                  for (final entry in interpreted.entities.entries)
                    Text('${entry.key}: ${entry.value}',
                        style: t.bodySecondary),
                  if (interpreted.intent != 'unknown' &&
                      interpreted.intent.isNotEmpty) ...[
                    const SizedBox(height: Space.md),
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: AppButton(
                        label: l10n.voiceConfirmCreate,
                        icon: Icons.check_rounded,
                        loading: _confirming,
                        onPressed: _confirming ? null : _confirm,
                      ),
                    ),
                  ],
                ],
              ],
            ),
          ),
          if (_linkedEntity != null) ...[
            const SizedBox(height: Space.lg),
            AppPanel(
              title:
                  l10n.p5VoiceLinked(_linkedEntity!.type, _linkedEntity!.title),
              child: CitationChips(citations: [_linkedEntity!]),
            ),
          ],
          const SizedBox(height: Space.lg),
          const _RecentTranscriptions(),
          const SizedBox(height: Space.xl),
        ],
      ),
    );
  }
}

/// Recent transcriptions with their linked note/task, when any.
class _RecentTranscriptions extends ConsumerWidget {
  const _RecentTranscriptions();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final t = context.type;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final items = ref.watch(transcriptionsProvider);
    // Empty/error states are already covered by the panels above;
    // don't duplicate their messages.
    if (items.hasError ||
        (items.hasValue && (items.value?.isEmpty ?? true))) {
      return const SizedBox.shrink();
    }
    return AppPanel(
      title: l10n.voiceTranscriptionTitle,
      child: AsyncRegion<List<Transcription>>(
        value: items,
        loading: const SkeletonRows(rows: 2),
        isEmpty: (list) => list.isEmpty,
        empty: EmptyState(
          compact: true,
          icon: Icons.mic_none_outlined,
          title: l10n.voiceNoTranscription,
        ),
        onRetry: () => ref.invalidate(transcriptionsProvider),
        builder: (list) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final item in list.take(10)) ...[
              Wrap(
                spacing: Space.sm,
                runSpacing: Space.xs,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  AppBadge(
                    label: '${l10n.voiceStatusLabel}: ${item.status}',
                    tone: item.isFailed
                        ? BadgeTone.error
                        : item.isTerminal
                            ? BadgeTone.success
                            : BadgeTone.warning,
                    dot: true,
                  ),
                  if (item.createdAt != null)
                    Text(formatAppDateTime(item.createdAt!, locale),
                        style: t.caption),
                  if (item.text.trim().isNotEmpty)
                    Text(item.text.trim(), style: t.body),
                ],
              ),
              if (item.linkedEntity != null) ...[
                const SizedBox(height: Space.xs),
                CitationChips(citations: [item.linkedEntity!]),
              ],
              const SizedBox(height: Space.md),
            ],
          ],
        ),
      ),
    );
  }
}
