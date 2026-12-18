import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../l10n/l10n_context.dart';

/// Quick-select preset quantities offered in the keyboard accessory bar
/// and quick-pick menu.
const List<int> defaultQuantityPresets = [1, 2, 3, 5, 10, 20];

/// Callback interface allowing an external accessory bar to apply or commit
/// the currently focused [QuantitySelector].
class QuantitySelectorSession {
  const QuantitySelectorSession({
    required this.applyQuantity,
    required this.commitAndUnfocus,
  });

  final Future<void> Function(int quantity) applyQuantity;
  final VoidCallback commitAndUnfocus;
}

/// Reusable `- [ qty ] +` stepper + direct numeric input that keeps itself
/// scrolled into view above the soft keyboard and commits reliably on
/// submit, blur, step, or preset selection.
class QuantitySelector extends StatefulWidget {
  const QuantitySelector({
    super.key,
    required this.quantity,
    required this.onQuantityChanged,
    this.inputKey,
    this.enabled = true,
    this.minQuantity = 1,
    this.maxDigits = 4,
    this.onRemove,
    this.onError,
    this.onEditingChanged,
    this.showQuickMenu = false,
  });

  final int quantity;
  final Future<void> Function(int quantity) onQuantityChanged;
  final Key? inputKey;
  final bool enabled;
  final int minQuantity;
  final int maxDigits;
  final Future<void> Function()? onRemove;
  final void Function(Object error)? onError;
  final void Function(QuantitySelectorSession? session)? onEditingChanged;
  final bool showQuickMenu;

  @override
  State<QuantitySelector> createState() => _QuantitySelectorState();
}

class _QuantitySelectorState extends State<QuantitySelector>
    with WidgetsBindingObserver {
  late final TextEditingController _controller;
  late final FocusNode _focusNode;
  bool _suppressBlurCommit = false;
  bool _wasFocused = false;
  int? _pendingQuantity;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _controller = TextEditingController(text: '${widget.quantity}');
    _focusNode = FocusNode()..addListener(_handleFocusChange);
  }

  @override
  void didUpdateWidget(covariant QuantitySelector oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.quantity != oldWidget.quantity) {
      _pendingQuantity = null;
    }
    if (!_focusNode.hasFocus && _pendingQuantity == null) {
      final expected = '${widget.quantity}';
      if (_controller.text != expected) {
        _controller.text = expected;
      }
    }
  }

  @override
  void didChangeMetrics() {
    if (!mounted || !_focusNode.hasFocus) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _focusNode.hasFocus) {
        _ensureFieldVisible();
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    if (_wasFocused) {
      final notify = widget.onEditingChanged;
      if (notify != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) => notify(null));
      }
    }
    _focusNode.removeListener(_handleFocusChange);
    _focusNode.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _ensureFieldVisible() {
    if (!mounted) return;
    Scrollable.ensureVisible(
      context,
      alignment: 0.25,
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOut,
    );
  }

  void _handleFocusChange() {
    final hasFocus = _focusNode.hasFocus;
    if (hasFocus == _wasFocused) return;
    _wasFocused = hasFocus;

    if (hasFocus) {
      widget.onEditingChanged?.call(
        QuantitySelectorSession(
          applyQuantity: _applyPresetQuantity,
          commitAndUnfocus: () {
            if (_focusNode.hasFocus) {
              _focusNode.unfocus();
            }
          },
        ),
      );
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !_focusNode.hasFocus) return;
        _controller.selection = TextSelection(
          baseOffset: 0,
          extentOffset: _controller.text.length,
        );
        _ensureFieldVisible();
      });
      return;
    }

    widget.onEditingChanged?.call(null);
    if (_suppressBlurCommit) {
      _suppressBlurCommit = false;
      return;
    }
    _commitTypedQuantity();
  }

  Future<void> _runQuantityAction(
    Future<void> Function() action, {
    int? optimisticQuantity,
  }) async {
    if (optimisticQuantity != null && mounted) {
      setState(() {
        _pendingQuantity = optimisticQuantity;
        _controller.text = '$optimisticQuantity';
      });
    }
    try {
      await action();
      if (mounted) {
        setState(() {
          _pendingQuantity = null;
          if (!_focusNode.hasFocus) {
            _controller.text = '${widget.quantity}';
          }
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _pendingQuantity = null;
        _controller.text = '${widget.quantity}';
      });
      widget.onError?.call(e);
    }
  }

  Future<void> _applyPresetQuantity(int target) async {
    if (!widget.enabled) return;
    if (_focusNode.hasFocus) {
      _suppressBlurCommit = true;
      _focusNode.unfocus();
    }
    await _commitTargetQuantity(target);
  }

  Future<void> _commitTargetQuantity(int parsed) async {
    if (parsed <= 0 && widget.minQuantity <= 0 && widget.onRemove != null) {
      await _runQuantityAction(widget.onRemove!);
      return;
    }
    final clamped = parsed < widget.minQuantity ? widget.minQuantity : parsed;
    if (clamped == widget.quantity) {
      _pendingQuantity = null;
      _controller.text = '${widget.quantity}';
      return;
    }
    await _runQuantityAction(
      () => widget.onQuantityChanged(clamped),
      optimisticQuantity: clamped,
    );
  }

  Future<void> _commitTypedQuantity() async {
    final raw = _controller.text.trim();
    if (raw.isEmpty) {
      _controller.text = '${widget.quantity}';
      return;
    }
    final parsed = int.tryParse(raw);
    if (parsed == null || parsed < 0) {
      _controller.text = '${widget.quantity}';
      return;
    }
    await _commitTargetQuantity(parsed);
  }

  int _currentBaseQuantity() {
    if (_focusNode.hasFocus) {
      final typed = int.tryParse(_controller.text.trim());
      if (typed != null && typed >= 0) return typed;
    }
    return _pendingQuantity ?? widget.quantity;
  }

  void _handleStep(int delta) {
    if (!widget.enabled) return;
    final baseQty = _currentBaseQuantity();
    if (_focusNode.hasFocus) {
      _suppressBlurCommit = true;
      _focusNode.unfocus();
    }
    final nextQty = baseQty + delta;
    if (nextQty <= 0 && widget.minQuantity <= 0 && widget.onRemove != null) {
      _runQuantityAction(widget.onRemove!);
      return;
    }
    if (nextQty < widget.minQuantity) {
      _controller.text = '${widget.quantity}';
      return;
    }
    _runQuantityAction(
      () => widget.onQuantityChanged(nextQty),
      optimisticQuantity: nextQty,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final canDecrement =
        widget.enabled &&
        (_currentBaseQuantity() > widget.minQuantity ||
            (widget.minQuantity <= 0 && widget.onRemove != null));

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          icon: const Icon(Icons.remove, size: 18),
          visualDensity: VisualDensity.compact,
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 34, minHeight: 38),
          onPressed: canDecrement ? () => _handleStep(-1) : null,
        ),
        SizedBox(
          width: 58,
          child: TextField(
            key: widget.inputKey,
            controller: _controller,
            focusNode: _focusNode,
            readOnly: !widget.enabled,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.done,
            textAlign: TextAlign.center,
            textAlignVertical: TextAlignVertical.center,
            scrollPadding: const EdgeInsets.only(bottom: 120),
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w600,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(widget.maxDigits),
            ],
            decoration: InputDecoration(
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 6,
                vertical: 8,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            onSubmitted: (_) {
              _suppressBlurCommit = true;
              _focusNode.unfocus();
              _commitTypedQuantity();
            },
          ),
        ),
        IconButton(
          icon: const Icon(Icons.add, size: 18),
          visualDensity: VisualDensity.compact,
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 34, minHeight: 38),
          onPressed: widget.enabled ? () => _handleStep(1) : null,
        ),
        if (widget.showQuickMenu)
          PopupMenuButton<int>(
            tooltip: context.l10n.apply,
            enabled: widget.enabled,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 28, minHeight: 38),
            icon: const Icon(Icons.keyboard_arrow_down, size: 18),
            onSelected: _applyPresetQuantity,
            itemBuilder: (_) => [
              for (final preset in defaultQuantityPresets)
                PopupMenuItem<int>(
                  value: preset,
                  child: Text('$preset'),
                ),
            ],
          ),
      ],
    );
  }
}

/// Floating accessory bar shown above the keyboard while editing a quantity
/// field so users on iOS/Android can either tap a preset (`1`, `2`, `3`, `5`,
/// `10`, `20`) or tap Apply/Done even when the numeric keypad lacks a Return key.
class QuantityKeyboardBar extends StatelessWidget {
  const QuantityKeyboardBar({
    super.key,
    required this.session,
    this.presets = defaultQuantityPresets,
  });

  final QuantitySelectorSession session;
  final List<int> presets;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      key: const ValueKey('quantity_keyboard_bar'),
      elevation: 6,
      color: theme.colorScheme.surfaceContainerHigh,
      child: Container(
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(color: theme.colorScheme.outlineVariant),
          ),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        child: Row(
          children: [
            Expanded(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final preset in presets) ...[
                      ActionChip(
                        key: ValueKey('qty_preset_$preset'),
                        label: Text('$preset'),
                        visualDensity: VisualDensity.compact,
                        onPressed: () => session.applyQuantity(preset),
                      ),
                      const SizedBox(width: 6),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(width: 8),
            FilledButton.tonalIcon(
              key: const ValueKey('qty_keyboard_apply_button'),
              onPressed: session.commitAndUnfocus,
              icon: const Icon(Icons.check, size: 18),
              label: Text(context.l10n.apply),
            ),
          ],
        ),
      ),
    );
  }
}
