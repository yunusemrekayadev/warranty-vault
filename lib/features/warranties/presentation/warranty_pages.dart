import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/bootstrap.dart';
import '../../../core/strings.dart';
import '../../../core/theme.dart';
import '../../../core/widgets.dart';
import '../domain/warranty.dart';
import '../domain/warranty_repository.dart';
import 'vault_controller.dart';

class VaultPage extends StatelessWidget {
  const VaultPage({
    required this.title,
    required this.child,
    this.bottom,
    super.key,
  });
  final String title;
  final Widget child;

  /// Optional content pinned to the bottom of the page, such as actions.
  final Widget? bottom;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(title)),
    bottomNavigationBar: bottom == null
        ? null
        : SafeArea(
            child: Align(
              heightFactor: 1,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 660),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                  child: SizedBox(width: double.infinity, child: bottom),
                ),
              ),
            ),
          ),
    body: SafeArea(
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 660),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            children: [child],
          ),
        ),
      ),
    ),
  );
}

class WarrantyRoute extends StatelessWidget {
  const WarrantyRoute({required this.id, this.editing = false, super.key});
  final String id;
  final bool editing;

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<VaultController>();
    final record = controller.find(id);
    final s = context.strings;
    if (record != null) {
      return editing
          ? WarrantyForm(record: record)
          : WarrantyDetail(record: record);
    }
    return VaultPage(
      title: s.details,
      child: controller.loading
          ? const LinearProgressIndicator()
          : EmptyState(
              title: controller.issue == null ? s.missing : s.storageError,
              icon: controller.issue == null
                  ? Icons.search_off_rounded
                  : Icons.cloud_off_rounded,
              tone: controller.issue == null
                  ? null
                  : Theme.of(context).colorScheme.error,
              action: Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.center,
                children: [
                  if (controller.issue != null)
                    FilledButton.tonalIcon(
                      onPressed: controller.load,
                      icon: const Icon(Icons.refresh_rounded),
                      label: Text(s.retry),
                    ),
                  TextButton.icon(
                    onPressed: () => context.go('/'),
                    icon: const Icon(Icons.arrow_back_rounded),
                    label: Text(s.back),
                  ),
                ],
              ),
            ),
    );
  }
}

class WarrantyForm extends StatefulWidget {
  const WarrantyForm({this.record, super.key});
  final Warranty? record;

  @override
  State<WarrantyForm> createState() => _WarrantyFormState();
}

class _WarrantyFormState extends State<WarrantyForm> {
  final _form = GlobalKey<FormState>();
  late final _product = TextEditingController(text: widget.record?.product);
  late final _store = TextEditingController(text: widget.record?.store);
  late DateTime? _expiry = widget.record?.expiresOn;
  ReceiptChange _receipt = const KeepReceipt();
  VaultIssue? _issue;
  bool _saving = false;
  bool _picking = false;

  bool get _hasReceipt => switch (_receipt) {
    KeepReceipt() => widget.record?.hasReceipt ?? false,
    ReplaceReceipt() => true,
    RemoveReceipt() => false,
  };

  @override
  void dispose() {
    _product.dispose();
    _store.dispose();
    super.dispose();
  }

  Future<void> _selectDate(FormFieldState<DateTime> field) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _expiry ?? DateTime(now.year + 1, now.month, now.day),
      firstDate: DateTime(1900),
      lastDate: DateTime(2200, 12, 31),
    );
    if (!mounted || picked == null) return;
    _expiry = calendarDay(picked);
    field.didChange(_expiry);
  }

  Future<void> _attach() async {
    setState(() {
      _picking = true;
      _issue = null;
    });
    try {
      final bytes = await context.read<PickReceipt>()();
      if (bytes == null) return;
      if (!WarrantyInput.validReceipt(bytes)) {
        throw const VaultException(VaultIssue.invalidReceipt);
      }
      try {
        final codec = await ui.instantiateImageCodec(
          bytes,
          targetWidth: 800,
          allowUpscaling: false,
        );
        try {
          final frame = await codec.getNextFrame();
          frame.image.dispose();
        } finally {
          codec.dispose();
        }
      } on Exception {
        throw const VaultException(VaultIssue.invalidReceipt);
      }
      if (mounted) setState(() => _receipt = ReplaceReceipt(bytes));
    } on VaultException catch (error) {
      if (mounted) setState(() => _issue = error.issue);
    } on Exception {
      if (mounted) setState(() => _issue = VaultIssue.storage);
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _issue = null;
    });
    final result = await context.read<VaultController>().save(
      WarrantyInput(
        product: _product.text,
        store: _store.text,
        expiresOn: _expiry!,
        receipt: _receipt,
      ),
      id: widget.record?.id,
    );
    if (!mounted) return;
    if (result case Failure(:final issue)) {
      setState(() {
        _issue = issue;
        _saving = false;
      });
      return;
    }
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(context.strings.saved)));
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/');
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.strings;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final busy = _saving || _picking;
    final newReceipt = switch (_receipt) {
      ReplaceReceipt(:final bytes) => bytes,
      _ => null,
    };
    return VaultPage(
      title: widget.record == null ? s.add : s.editTitle,
      bottom: FilledButton.icon(
        onPressed: busy ? null : _save,
        icon: _saving
            ? SizedBox.square(
                dimension: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2.4,
                  color: colors.onSurface.withValues(alpha: 0.5),
                ),
              )
            : const Icon(Icons.check_rounded),
        label: Text(s.save),
      ),
      child: Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (busy)
              const Padding(
                padding: EdgeInsets.only(bottom: 12),
                child: LinearProgressIndicator(),
              ),
            SectionCard(
              title: s.productDetails,
              icon: Icons.inventory_2_outlined,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextFormField(
                    controller: _product,
                    enabled: !busy,
                    textInputAction: TextInputAction.next,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: InputDecoration(
                      labelText: s.product,
                      prefixIcon: const Icon(Icons.devices_other_rounded),
                    ),
                    validator: (value) =>
                        WarrantyInput.validProduct(value ?? '')
                        ? null
                        : s.requiredProduct,
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _store,
                    enabled: !busy,
                    textCapitalization: TextCapitalization.words,
                    decoration: InputDecoration(
                      labelText: s.store,
                      prefixIcon: const Icon(Icons.storefront_outlined),
                    ),
                    validator: (value) =>
                        (value?.trim().length ?? 0) >
                            WarrantyInput.maxTextLength
                        ? s.tooLong
                        : null,
                  ),
                  const SizedBox(height: 14),
                  FormField<DateTime>(
                    initialValue: _expiry,
                    validator: (value) => value == null ? s.requiredDate : null,
                    builder: (field) => InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: busy ? null : () => _selectDate(field),
                      child: InputDecorator(
                        isEmpty: false,
                        decoration: InputDecoration(
                          labelText: s.expiry,
                          errorText: field.errorText,
                          enabled: !busy,
                          prefixIcon: const Icon(Icons.event_rounded),
                          suffixIcon: const Icon(Icons.expand_more_rounded),
                        ),
                        child: Text(
                          _expiry == null
                              ? s.selectDate
                              : MaterialLocalizations.of(context)
                                    .formatMediumDate(_expiry!),
                          style: theme.textTheme.bodyLarge?.copyWith(
                            color: _expiry == null
                                ? colors.primary
                                : colors.onSurface,
                            fontWeight: _expiry == null
                                ? FontWeight.w600
                                : FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            SectionCard(
              title: s.receipt,
              subtitle: s.receiptHelp,
              icon: Icons.receipt_long_outlined,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: _hasReceipt
                          ? colors.primaryContainer.withValues(alpha: 0.45)
                          : colors.surfaceContainer,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: _hasReceipt
                            ? colors.primary.withValues(alpha: 0.35)
                            : colors.outlineVariant,
                      ),
                    ),
                    child: Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: SizedBox.square(
                            dimension: 56,
                            child: newReceipt != null
                                ? Image.memory(
                                    newReceipt,
                                    fit: BoxFit.cover,
                                    gaplessPlayback: true,
                                    excludeFromSemantics: true,
                                    errorBuilder: (context, error, stack) =>
                                        const Icon(Icons.image_outlined),
                                  )
                                : ColoredBox(
                                    color: colors.surfaceContainerHighest,
                                    child: Icon(
                                      _hasReceipt
                                          ? Icons.receipt_long_rounded
                                          : Icons.add_photo_alternate_outlined,
                                      color: _hasReceipt
                                          ? colors.primary
                                          : colors.onSurfaceVariant,
                                    ),
                                  ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Text(
                            newReceipt != null
                                ? s.receiptNew
                                : (_hasReceipt
                                      ? s.receiptAttached
                                      : s.noReceipt),
                            style: theme.textTheme.titleSmall,
                          ),
                        ),
                        if (_hasReceipt)
                          Icon(
                            Icons.check_circle_rounded,
                            color: VaultPalette.of(context).success,
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      OutlinedButton.icon(
                        onPressed: busy ? null : _attach,
                        icon: Icon(
                          _hasReceipt
                              ? Icons.swap_horiz_rounded
                              : Icons.attach_file_rounded,
                        ),
                        label: Text(_hasReceipt ? s.replace : s.attach),
                      ),
                      if (_hasReceipt)
                        TextButton.icon(
                          style: TextButton.styleFrom(
                            foregroundColor: colors.error,
                            minimumSize: const Size(64, 52),
                          ),
                          onPressed: busy
                              ? null
                              : () => setState(
                                  () => _receipt = const RemoveReceipt(),
                                ),
                          icon: const Icon(Icons.delete_outline_rounded),
                          label: Text(s.remove),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            if (_issue case final issue?) ...[
              const SizedBox(height: 16),
              Semantics(
                liveRegion: true,
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: colors.errorContainer,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.error_outline_rounded,
                        color: colors.onErrorContainer,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          issueText(s, issue),
                          style: TextStyle(color: colors.onErrorContainer),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class WarrantyDetail extends StatefulWidget {
  const WarrantyDetail({required this.record, super.key});
  final Warranty record;

  @override
  State<WarrantyDetail> createState() => _WarrantyDetailState();
}

class _WarrantyDetailState extends State<WarrantyDetail> {
  bool busy = false;

  Future<void> _viewReceipt() async {
    setState(() => busy = true);
    final result = await context.read<VaultController>().repository.readReceipt(
      widget.record.id,
    );
    if (!mounted) return;
    setState(() => busy = false);
    switch (result) {
      case Failure(:final issue):
        _message(issueText(context.strings, issue));
      case Success<Uint8List>(:final value):
        await showDialog<void>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(context.strings.receipt),
            content: SizedBox(
              width: 460,
              height: 360,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: ColoredBox(
                  color: Theme.of(context).colorScheme.surfaceContainer,
                  child: InteractiveViewer(
                    child: Image.memory(
                      value,
                      semanticLabel: context.strings.receiptImage,
                      fit: BoxFit.contain,
                      errorBuilder: (context, error, stack) =>
                          Center(child: Text(context.strings.invalidReceipt)),
                    ),
                  ),
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(context.strings.close),
              ),
            ],
          ),
        );
    }
  }

  void _message(String message) =>
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));

  Future<void> _delete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: Icon(
          Icons.delete_forever_rounded,
          color: Theme.of(context).colorScheme.error,
        ),
        title: Text(context.strings.delete),
        content: Text(context.strings.confirmDelete),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(context.strings.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
              foregroundColor: Theme.of(context).colorScheme.onError,
              minimumSize: const Size(64, 44),
            ),
            onPressed: () => Navigator.pop(context, true),
            child: Text(context.strings.delete),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;
    final controller = context.read<VaultController>();
    setState(() => busy = true);
    final result = await controller.repository.delete(widget.record.id);
    if (!mounted) return;
    switch (result) {
      case Success():
        _message(context.strings.deleted);
        context.go('/');
        await controller.load();
      case Failure(:final issue):
        setState(() => busy = false);
        _message(issueText(context.strings, issue));
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.strings;
    final record = widget.record;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final today = context.watch<VaultController>().today;
    final status = record.statusOn(today);
    final style = StatusStyle.of(context, status);
    return VaultPage(
      title: s.details,
      bottom: Row(
        children: [
          Expanded(
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: colors.error,
                side: BorderSide(color: colors.error.withValues(alpha: 0.5)),
              ),
              onPressed: busy ? null : _delete,
              icon: const Icon(Icons.delete_outline_rounded),
              label: Text(s.delete, overflow: TextOverflow.ellipsis),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: FilledButton.icon(
              onPressed: busy
                  ? null
                  : () {
                      ScaffoldMessenger.of(context).removeCurrentSnackBar();
                      context.push('/warranty/${record.id}/edit');
                    },
              icon: const Icon(Icons.edit_rounded),
              label: Text(s.edit),
            ),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(26),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  style.container,
                  style.container.withValues(alpha: 0.35),
                ],
              ),
              border: Border.all(color: style.color.withValues(alpha: 0.25)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    IconBadge(
                      icon: productIcon(record.product),
                      size: 56,
                      background: colors.surfaceContainerLowest,
                      color: style.color,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Align(
                        alignment: AlignmentDirectional.topEnd,
                        child: StatusPill(
                          status: status,
                          label: statusText(s, status),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Text(record.product, style: theme.textTheme.headlineSmall),
                if (record.store.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(
                        Icons.storefront_outlined,
                        size: 18,
                        color: colors.onSurfaceVariant,
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          record.store,
                          style: theme.textTheme.titleSmall?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
          SectionCard(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
            child: Column(
              children: [
                InfoRow(
                  icon: Icons.event_rounded,
                  label: s.expiry,
                  value: Text(
                    MaterialLocalizations.of(context)
                        .formatShortDate(record.expiresOn),
                  ),
                ),
                const Divider(),
                InfoRow(
                  icon: Icons.hourglass_bottom_rounded,
                  label: s.timeLeft,
                  value: Text(
                    remainingText(s, record, today),
                    style: TextStyle(color: style.color),
                  ),
                ),
                const Divider(),
                InfoRow(
                  icon: Icons.receipt_long_outlined,
                  label: s.receipt,
                  value: record.hasReceipt
                      ? Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: TextButton.icon(
                            style: TextButton.styleFrom(
                              padding: EdgeInsets.zero,
                              visualDensity: VisualDensity.compact,
                            ),
                            onPressed: busy ? null : _viewReceipt,
                            icon: const Icon(
                              Icons.visibility_outlined,
                              size: 18,
                            ),
                            label: Text(s.openReceipt),
                          ),
                        )
                      : Text(
                          s.noReceipt,
                          style: TextStyle(color: colors.onSurfaceVariant),
                        ),
                ),
              ],
            ),
          ),
          if (busy) ...[
            const SizedBox(height: 16),
            const LinearProgressIndicator(),
          ],
        ],
      ),
    );
  }
}
