import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/strings.dart';
import '../domain/warranty.dart';
import 'vault_controller.dart';

class Dashboard extends StatefulWidget {
  const Dashboard({super.key});

  @override
  State<Dashboard> createState() => _DashboardState();
}

class _DashboardState extends State<Dashboard> {
  WarrantyStatus? filter;
  String query = '';

  String _fold(String value) =>
      value.toLowerCase().replaceAll('i\u0307', 'i').replaceAll('ı', 'i');

  @override
  Widget build(BuildContext context) {
    final s = context.strings;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final controller = context.watch<VaultController>();
    final today = controller.today;
    final count = <WarrantyStatus, int>{};
    final visible = <Warranty>[];
    for (final record in controller.records) {
      final status = record.statusOn(today);
      count.update(status, (value) => value + 1, ifAbsent: () => 1);
      if ((filter == null || status == filter) &&
          _fold('${record.product} ${record.store}').contains(_fold(query))) {
        visible.add(record);
      }
    }
    return Scaffold(
      appBar: AppBar(
        backgroundColor: colors.surface,
        titleSpacing: 24,
        title: Row(
          children: [
            Icon(Icons.shield_outlined, color: colors.primary),
            const SizedBox(width: 10),
            Flexible(child: Text(s.appTitle, overflow: TextOverflow.ellipsis)),
          ],
        ),
        actions: [
          IconButton(
            tooltip: s.settings,
            onPressed: () => context.push('/settings'),
            icon: const Icon(Icons.settings_outlined),
          ),
          const SizedBox(width: 12),
        ],
      ),
      body: SafeArea(
        child: SelectionArea(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1072),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 40),
                children: [
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: colors.primaryContainer,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 24,
                      runSpacing: 20,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              s.title,
                              style: theme.textTheme.headlineMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: colors.onPrimaryContainer,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              s.introduction,
                              style: theme.textTheme.bodyLarge?.copyWith(
                                color: colors.onPrimaryContainer,
                              ),
                            ),
                          ],
                        ),
                        FilledButton.icon(
                          onPressed: () {
                            ScaffoldMessenger.of(context)
                                .removeCurrentSnackBar();
                            context.push('/new');
                          },
                          icon: const Icon(Icons.add),
                          label: Text(s.add),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (controller.records.isNotEmpty)
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        ChoiceChip(
                          label: Text(
                            '${s.all} · ${controller.records.length}',
                          ),
                          selected: filter == null,
                          onSelected: (_) => setState(() => filter = null),
                        ),
                        for (final status in WarrantyStatus.values)
                          ChoiceChip(
                            label: Text(
                              '${statusText(s, status)} · ${count[status] ?? 0}',
                            ),
                            selected: filter == status,
                            onSelected: (selected) => setState(
                              () => filter = selected ? status : null,
                            ),
                          ),
                      ],
                    ),
                  if (controller.records.isNotEmpty) ...[
                    const SizedBox(height: 20),
                    TextField(
                      onChanged: (value) =>
                          setState(() => query = value.trim()),
                      decoration: InputDecoration(
                        labelText: s.search,
                        prefixIcon: const Icon(Icons.search),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                  if (controller.loading)
                    const LinearProgressIndicator()
                  else if (controller.issue case final issue?)
                    _Notice(
                      title: issueText(s, issue),
                      icon: Icons.error_outline,
                      action: TextButton(
                        onPressed: controller.load,
                        child: Text(s.retry),
                      ),
                    )
                  else if (visible.isEmpty)
                    _Notice(
                      title: controller.records.isEmpty ? s.empty : s.noMatches,
                      description: controller.records.isEmpty
                          ? s.emptyHelp
                          : null,
                      icon: Icons.inventory_2_outlined,
                    )
                  else ...[
                    Text(s.portfolio, style: theme.textTheme.titleLarge),
                    const SizedBox(height: 12),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final width = constraints.maxWidth;
                        final columns = width >= 720 ? 2 : 1;
                        return Wrap(
                          spacing: 12,
                          runSpacing: 12,
                          children: [
                            for (final record in visible)
                              SizedBox(
                                width: (width - (columns - 1) * 12) / columns,
                                child: _WarrantyCard(
                                  record: record,
                                  today: today,
                                ),
                              ),
                          ],
                        );
                      },
                    ),
                  ],
                  const SizedBox(height: 22),
                  Wrap(
                    spacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Icon(
                        Icons.lock_outline,
                        size: 16,
                        color: colors.onSurfaceVariant,
                      ),
                      Text(
                        s.local,
                        style: TextStyle(color: colors.onSurfaceVariant),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice({
    required this.title,
    required this.icon,
    this.description,
    this.action,
  });

  final String title;
  final IconData icon;
  final String? description;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 42, horizontal: 20),
      child: Column(
        children: [
          Icon(icon, size: 30, color: Theme.of(context).colorScheme.primary),
          const SizedBox(height: 12),
          Text(
            title,
            style: Theme.of(context).textTheme.titleLarge,
            textAlign: TextAlign.center,
          ),
          if (description case final message?) ...[
            const SizedBox(height: 6),
            Text(message, textAlign: TextAlign.center),
          ],
          ?action,
        ],
      ),
    ),
  );
}

class _WarrantyCard extends StatelessWidget {
  const _WarrantyCard({required this.record, required this.today});

  final Warranty record;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final s = context.strings;
    final theme = Theme.of(context);
    final status = record.statusOn(today);
    final label = statusText(s, status);
    final color = switch (status) {
      WarrantyStatus.active => theme.colorScheme.primary,
      WarrantyStatus.expiring => theme.colorScheme.tertiary,
      WarrantyStatus.expired => theme.colorScheme.error,
    };
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
          ScaffoldMessenger.of(context).removeCurrentSnackBar();
          context.push('/warranty/${record.id}');
        },
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(record.product, style: theme.textTheme.titleLarge),
              if (record.store.isNotEmpty) Text(record.store),
              const SizedBox(height: 10),
              Text(
                MaterialLocalizations.of(context)
                    .formatShortDate(record.expiresOn),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    label,
                    style: TextStyle(color: color, fontWeight: FontWeight.w600),
                  ),
                  if (record.hasReceipt)
                    Tooltip(
                      message: s.receipt,
                      child: const Icon(Icons.receipt_long_outlined, size: 18),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
