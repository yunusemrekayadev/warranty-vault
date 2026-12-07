import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/bootstrap.dart';
import '../../../core/strings.dart';
import '../domain/warranty.dart';
import '../domain/warranty_repository.dart';
import 'vault_controller.dart';

class VaultPage extends StatelessWidget {
  const VaultPage({required this.title, required this.child, super.key});
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(title)),
    body: SafeArea(
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 620),
          child: ListView(padding: const EdgeInsets.all(24), children: [child]),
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
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(controller.issue == null ? s.missing : s.storageError),
                if (controller.issue != null)
                  TextButton(onPressed: controller.load, child: Text(s.retry)),
                TextButton(
                  onPressed: () => context.go('/'),
                  child: Text(s.back),
                ),
              ],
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
    final busy = _saving || _picking;
    return VaultPage(
      title: widget.record == null ? s.add : s.editTitle,
      child: Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (busy) const LinearProgressIndicator(),
            TextFormField(
              controller: _product,
              enabled: !busy,
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(labelText: s.product),
              validator: (value) => WarrantyInput.validProduct(value ?? '')
                  ? null
                  : s.requiredProduct,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _store,
              enabled: !busy,
              decoration: InputDecoration(labelText: s.store),
              validator: (value) =>
                  (value?.trim().length ?? 0) > WarrantyInput.maxTextLength
                  ? s.tooLong
                  : null,
            ),
            const SizedBox(height: 16),
            FormField<DateTime>(
              initialValue: _expiry,
              validator: (value) => value == null ? s.requiredDate : null,
              builder: (field) => InputDecorator(
                decoration: InputDecoration(
                  labelText: s.expiry,
                  errorText: field.errorText,
                ),
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton.icon(
                    onPressed: busy ? null : () => _selectDate(field),
                    icon: const Icon(Icons.calendar_today_outlined),
                    label: Text(
                      _expiry == null
                          ? s.selectDate
                          : MaterialLocalizations.of(context)
                                .formatShortDate(_expiry!),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),
            Text(s.receipt, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(s.receiptHelp),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: busy ? null : _attach,
                  icon: const Icon(Icons.attach_file),
                  label: Text(_hasReceipt ? s.replace : s.attach),
                ),
                if (_hasReceipt)
                  TextButton(
                    onPressed: busy
                        ? null
                        : () =>
                              setState(() => _receipt = const RemoveReceipt()),
                    child: Text(s.remove),
                  ),
              ],
            ),
            if (_issue case final issue?) ...[
              const SizedBox(height: 16),
              Semantics(
                liveRegion: true,
                child: Text(
                  issueText(s, issue),
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            ],
            const SizedBox(height: 24),
            FilledButton(onPressed: busy ? null : _save, child: Text(s.save)),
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
        title: Text(context.strings.delete),
        content: Text(context.strings.confirmDelete),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(context.strings.cancel),
          ),
          FilledButton(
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
    return VaultPage(
      title: s.details,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(record.product, style: theme.textTheme.headlineMedium),
          if (record.store.isNotEmpty)
            Text(record.store, style: theme.textTheme.titleMedium),
          const SizedBox(height: 20),
          Text(s.expiry, style: theme.textTheme.titleMedium),
          Text(
            MaterialLocalizations.of(context).formatShortDate(record.expiresOn),
          ),
          Text(
            statusText(
              s,
              record.statusOn(context.watch<VaultController>().today),
            ),
          ),
          const SizedBox(height: 20),
          Text(s.receipt, style: theme.textTheme.titleMedium),
          if (record.hasReceipt)
            OutlinedButton.icon(
              onPressed: busy ? null : _viewReceipt,
              icon: const Icon(Icons.receipt_long_outlined),
              label: Text(s.openReceipt),
            )
          else
            Text(s.noReceipt),
          const SizedBox(height: 28),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                onPressed: busy
                    ? null
                    : () {
                        ScaffoldMessenger.of(context).removeCurrentSnackBar();
                        context.push('/warranty/${record.id}/edit');
                      },
                icon: const Icon(Icons.edit_outlined),
                label: Text(s.edit),
              ),
              OutlinedButton.icon(
                onPressed: busy ? null : _delete,
                icon: const Icon(Icons.delete_outline),
                label: Text(s.delete),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
