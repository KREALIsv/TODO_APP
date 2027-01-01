import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

import '../../../../global/themes/app_colors.dart';
import '../../../../global/themes/tokens.dart';
import '../../../../global/widgets/outlined_add_chip.dart';
import '../../domain/checklist_item.dart';

/// iOS Safari zooms the page when a focused `<input>` is under 16px.
/// Flutter mirrors [TextStyle.fontSize] onto that DOM node, so checklist
/// fields must stay at bodyLarge (16) — bodyMedium (14) cropped the editor.
const double _kMinMobileWebInputFontSize = 16;

typedef ChecklistChanged = void Function({
  required String? title,
  required List<ChecklistItem> items,
});

const _borderlessFieldDecoration = InputDecoration(
  isDense: true,
  filled: false,
  border: InputBorder.none,
  enabledBorder: InputBorder.none,
  focusedBorder: InputBorder.none,
  disabledBorder: InputBorder.none,
  errorBorder: InputBorder.none,
  focusedErrorBorder: InputBorder.none,
  contentPadding: EdgeInsets.symmetric(vertical: 2),
  hintText: 'Nuevo elemento',
);

/// Checklist section for tasks: action button to create, then subtask rows.
class ChecklistEditor extends StatefulWidget {
  const ChecklistEditor({
    super.key,
    required this.title,
    required this.items,
    required this.onChanged,
    this.showAddButton = true,
  });

  final String? title;
  final List<ChecklistItem> items;
  final ChecklistChanged onChanged;
  final bool showAddButton;

  @override
  State<ChecklistEditor> createState() => _ChecklistEditorState();
}

class _ChecklistEditorState extends State<ChecklistEditor> {
  static const _uuid = Uuid();
  final _addButtonKey = GlobalKey();
  OverlayEntry? _popoverOverlay;

  bool get _hasChecklist => widget.title != null;
  bool get _isAddMenuOpen => _popoverOverlay != null;

  void _toggleAddMenu() {
    if (_isAddMenuOpen) {
      _closeAddMenu();
    } else {
      _openAddMenu();
    }
  }

  void _closeAddMenu({bool notify = true}) {
    _popoverOverlay?.remove();
    _popoverOverlay = null;
    if (notify && mounted) setState(() {});
  }

  void _openAddMenu() {
    final anchorContext = _addButtonKey.currentContext;
    if (anchorContext == null) return;

    final anchorBox = anchorContext.findRenderObject() as RenderBox?;
    if (anchorBox == null || !anchorBox.hasSize) return;

    final overlayState = Overlay.of(context);
    final overlayBox =
        overlayState.context.findRenderObject() as RenderBox;
    final anchorOffset =
        anchorBox.localToGlobal(Offset.zero, ancestor: overlayBox);
    final anchorSize = anchorBox.size;
    final overlaySize = overlayBox.size;

    const margin = 16.0;
    const gap = 6.0;
    const maxPopoverWidth = 320.0;
    const estimatedPopoverHeight = 220.0;
    final popoverWidth = (overlaySize.width - margin * 2)
        .clamp(240.0, maxPopoverWidth)
        .toDouble();

    var left = anchorOffset.dx;
    if (left + popoverWidth > overlaySize.width - margin) {
      left = overlaySize.width - margin - popoverWidth;
    }
    left = left.clamp(margin, overlaySize.width - margin - popoverWidth);

    var top = anchorOffset.dy + anchorSize.height + gap;
    if (top + estimatedPopoverHeight > overlaySize.height - margin) {
      top = (anchorOffset.dy - estimatedPopoverHeight - gap)
          .clamp(margin, top);
    }

    _popoverOverlay = OverlayEntry(
      builder: (overlayContext) {
        return _AnchoredPopoverOverlay(
          left: left,
          top: top,
          width: popoverWidth,
          onDismiss: _closeAddMenu,
          child: _AddChecklistPopover(
            width: popoverWidth,
            onCancel: _closeAddMenu,
            onSubmit: _confirmAddChecklist,
          ),
        );
      },
    );
    overlayState.insert(_popoverOverlay!);
    setState(() {});
  }

  @override
  void dispose() {
    _closeAddMenu(notify: false);
    super.dispose();
  }

  void _confirmAddChecklist(String title) {
    _closeAddMenu();
    final resolved = title.trim().isEmpty ? 'Checklist' : title.trim();
    widget.onChanged(title: resolved, items: widget.items);
  }

  void _toggleItem(String id) {
    widget.onChanged(
      title: widget.title,
      items: widget.items
          .map(
            (item) => item.id == id
                ? item.copyWith(completed: !item.completed)
                : item,
          )
          .toList(),
    );
  }

  void _updateItemTitle(String id, String title) {
    widget.onChanged(
      title: widget.title,
      items: widget.items
          .map((item) => item.id == id ? item.copyWith(title: title) : item)
          .toList(),
    );
  }

  void _removeItem(String id) {
    widget.onChanged(
      title: widget.title,
      items: widget.items.where((item) => item.id != id).toList(),
    );
  }

  void _addItem() {
    if (_hasDraftItem) return;
    final nextOrder = widget.items.isEmpty
        ? 0
        : widget.items.map((e) => e.sortOrder).reduce((a, b) => a > b ? a : b) +
            1;
    widget.onChanged(
      title: widget.title,
      items: [
        ...widget.items,
        ChecklistItem(
          id: _uuid.v4(),
          title: '',
          sortOrder: nextOrder,
        ),
      ],
    );
    // Web: keep the new draft in view; focus comes from the draft row itself.
    if (kIsWeb) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        Scrollable.ensureVisible(
          context,
          alignment: 0.55,
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
        );
      });
    }
  }

  bool get _hasDraftItem =>
      widget.items.any((item) => item.title.trim().isEmpty);

  Future<void> _deleteChecklist() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Eliminar checklist'),
        content: const Text(
          '¿Eliminar la lista de comprobación y todos sus elementos?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    widget.onChanged(title: null, items: const []);
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    if (!_hasChecklist) {
      if (!widget.showAddButton) return const SizedBox.shrink();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Checklist', style: textTheme.labelLarge),
          const SizedBox(height: ThemeTokens.padding),
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedAddChip(
              key: _addButtonKey,
              label: 'Añadir checklist',
              onPressed: _toggleAddMenu,
            ),
          ),
        ],
      );
    }

    // Empty drafts are placeholders — don't inflate 0/1 progress.
    final countableItems = widget.items
        .where((item) => item.title.trim().isNotEmpty)
        .toList(growable: false);
    final total = countableItems.length;
    final done = countableItems.where((item) => item.completed).length;
    final progress = total == 0 ? 0.0 : done / total;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                widget.title!,
                style: textTheme.labelLarge,
              ),
            ),
            IconButton(
              tooltip: 'Eliminar checklist',
              onPressed: _deleteChecklist,
              icon: const Icon(Icons.more_horiz, size: 20),
            ),
          ],
        ),
        if (total > 0) ...[
          const SizedBox(height: ThemeTokens.padding),
          Row(
            children: [
              Text(
                '$done/$total',
                style: textTheme.labelSmall?.copyWith(
                  color: AppColors.neutral60,
                ),
              ),
              const SizedBox(width: ThemeTokens.padding),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 6,
                    backgroundColor: AppColors.neutral20,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ],
          ),
        ],
        const SizedBox(height: ThemeTokens.padding),
        for (var i = 0; i < widget.items.length; i++) ...[
          if (i > 0) const SizedBox(height: ThemeTokens.padding),
          _ChecklistItemRow(
            item: widget.items[i],
            onToggle: () => _toggleItem(widget.items[i].id),
            onTitleChanged: (title) =>
                _updateItemTitle(widget.items[i].id, title),
            onDelete: () => _removeItem(widget.items[i].id),
          ),
        ],
        // Same label→content gap as TagsEditor / AttachmentsEditor (8).
        const SizedBox(height: ThemeTokens.padding),
        Align(
          alignment: Alignment.centerLeft,
          child: _hasDraftItem
              ? Tooltip(
                  message: 'Completa el elemento en curso',
                  child: OutlinedAddChip(
                    label: 'Añade un elemento',
                    onPressed: null,
                  ),
                )
              : OutlinedAddChip(
                  label: 'Añade un elemento',
                  onPressed: _addItem,
                ),
        ),
      ],
    );
  }
}

class _AnchoredPopoverOverlay extends StatelessWidget {
  const _AnchoredPopoverOverlay({
    required this.left,
    required this.top,
    required this.width,
    required this.onDismiss,
    required this.child,
  });

  final double left;
  final double top;
  final double width;
  final VoidCallback onDismiss;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(
          child: ModalBarrier(
            color: Colors.transparent,
            onDismiss: onDismiss,
          ),
        ),
        Positioned(
          left: left,
          top: top,
          width: width,
          child: child,
        ),
      ],
    );
  }
}

class _AddChecklistPopover extends StatefulWidget {
  const _AddChecklistPopover({
    required this.width,
    required this.onCancel,
    required this.onSubmit,
  });

  final double width;
  final VoidCallback onCancel;
  final ValueChanged<String> onSubmit;

  @override
  State<_AddChecklistPopover> createState() => _AddChecklistPopoverState();
}

class _AddChecklistPopoverState extends State<_AddChecklistPopover> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: 'Checklist');
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _controller.selection = TextSelection(
          baseOffset: 0,
          extentOffset: _controller.text.length,
        );
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() => widget.onSubmit(_controller.text);

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    return TapRegion(
      onTapOutside: (_) => widget.onCancel(),
      child: Material(
        elevation: 6,
        color: scheme.surface,
        shadowColor: Colors.black26,
        borderRadius: BorderRadius.circular(12),
        child: SizedBox(
          width: widget.width,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 12, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Añadir checklist',
                        style: textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Cerrar',
                      onPressed: widget.onCancel,
                      icon: const Icon(Icons.close, size: 18),
                      visualDensity: VisualDensity.compact,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(
                        minWidth: 32,
                        minHeight: 32,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _controller,
                  autofocus: true,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Título',
                    isDense: true,
                  ),
                  onSubmitted: (_) => _submit(),
                ),
                const SizedBox(height: 12),
                Align(
                  alignment: Alignment.centerRight,
                  child: FilledButton(
                    onPressed: _submit,
                    child: const Text('Añadir'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ChecklistItemRow extends StatefulWidget {
  const _ChecklistItemRow({
    required this.item,
    required this.onToggle,
    required this.onTitleChanged,
    required this.onDelete,
  });

  final ChecklistItem item;
  final VoidCallback onToggle;
  final ValueChanged<String> onTitleChanged;
  final VoidCallback onDelete;

  @override
  State<_ChecklistItemRow> createState() => _ChecklistItemRowState();
}

class _ChecklistItemRowState extends State<_ChecklistItemRow> {
  late final TextEditingController _controller;
  late final FocusNode _focusNode;
  bool _hovering = false;
  bool _focused = false;

  bool get _showActions => _hovering || _focused;
  bool get _isDraft => widget.item.title.trim().isEmpty;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.item.title);
    _focusNode = FocusNode();
    _focusNode.addListener(_onFocusChanged);
    // Autofocus new drafts so the cursor is ready to type (incl. web).
    // Blank-screen pan on Safari is mitigated by web/index.html
    // (focus preventScroll + scrollIntoView block) and ≥16px input font.
    if (_isDraft) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _isDraft) _focusNode.requestFocus();
      });
    }
  }

  void _onFocusChanged() {
    final focused = _focusNode.hasFocus;
    if (_focused != focused) {
      setState(() => _focused = focused);
    }
  }

  @override
  void didUpdateWidget(covariant _ChecklistItemRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.item.title != widget.item.title &&
        _controller.text != widget.item.title) {
      _controller.text = widget.item.title;
    }
  }

  @override
  void dispose() {
    _focusNode.removeListener(_onFocusChanged);
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final completed = widget.item.completed;
    final isDraft = _isDraft;
    final isEditing = _focused || isDraft;
    // Prefer bodyLarge (16): under 16px Safari zooms and crops the editor.
    final baseStyle = textTheme.bodyLarge ?? textTheme.bodyMedium;
    final inputFontSize = (baseStyle?.fontSize ?? _kMinMobileWebInputFontSize)
        .clamp(_kMinMobileWebInputFontSize, 22.0)
        .toDouble();

    return MouseRegion(
      onEnter: (_) => setState(() => _hovering = true),
      onExit: (_) => setState(() => _hovering = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOut,
        decoration: BoxDecoration(
          color: isEditing
              ? scheme.primaryContainer.withValues(alpha: 0.38)
              : _showActions
                  ? AppColors.neutral00
                  : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          border: isEditing
              ? Border.all(
                  color: scheme.primary.withValues(alpha: 0.42),
                  width: 1.5,
                )
              : null,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: ThemeTokens.padding,
            vertical: ThemeTokens.padding / 2,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              SizedBox(
                width: 24,
                height: 24,
                child: Checkbox(
                  value: completed,
                  onChanged: isDraft ? null : (_) => widget.onToggle(),
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  visualDensity: VisualDensity.compact,
                ),
              ),
              const SizedBox(width: ThemeTokens.padding),
              Expanded(
                child: TextField(
                  controller: _controller,
                  focusNode: _focusNode,
                  textCapitalization: TextCapitalization.sentences,
                  textInputAction: TextInputAction.done,
                  minLines: 1,
                  maxLines: 3,
                  // Zero on web: default/large scrollPadding + Safari focus
                  // scroll blanks the editor above the keyboard.
                  scrollPadding: kIsWeb
                      ? EdgeInsets.zero
                      : const EdgeInsets.fromLTRB(20, 24, 20, 48),
                  style: baseStyle?.copyWith(
                    fontSize: inputFontSize,
                    decoration:
                        completed ? TextDecoration.lineThrough : null,
                    color: completed ? AppColors.neutral60 : AppColors.black,
                    height: 1.35,
                  ),
                  decoration: _borderlessFieldDecoration,
                  onChanged: widget.onTitleChanged,
                  onSubmitted: (_) => _focusNode.unfocus(),
                ),
              ),
              AnimatedOpacity(
                duration: const Duration(milliseconds: 120),
                opacity: _showActions ? 1 : 0.35,
                child: IconButton(
                  tooltip: 'Eliminar elemento',
                  onPressed: widget.onDelete,
                  icon: const Icon(Icons.close, size: 16),
                  color: AppColors.neutral40,
                  // Keep the glyph compact but meet ≥44×44 touch target.
                  visualDensity: VisualDensity.standard,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: 44,
                    minHeight: 44,
                  ),
                  style: IconButton.styleFrom(
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    minimumSize: const Size(44, 44),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
