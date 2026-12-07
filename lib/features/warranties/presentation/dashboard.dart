import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/strings.dart';
import '../../../core/theme.dart';
import '../../../core/widgets.dart';
import '../domain/warranty.dart';
import 'vault_controller.dart';

class Dashboard extends StatefulWidget {
  const Dashboard({super.key});

  @override
  State<Dashboard> createState() => _DashboardState();
}

class _DashboardState extends State<Dashboard> {
  final _search = TextEditingController();
  WarrantyStatus? filter;
  String query = '';

  String _fold(String value) =>
      value.toLowerCase().replaceAll('i̇', 'i').replaceAll('ı', 'i');

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _openNew() {
    ScaffoldMessenger.of(context).removeCurrentSnackBar();
    context.push('/new');
  }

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
    visible.sort((a, b) => a.expiresOn.compareTo(b.expiresOn));
    final hasRecords = controller.records.isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 20,
        toolbarHeight: 68,
        title: Row(
          children: [
            const VaultLogo(size: 38),
            const SizedBox(width: 12),
            Flexible(child: Text(s.appTitle, overflow: TextOverflow.ellipsis)),
          ],
        ),
        actions: [
          IconButton.filledTonal(
            tooltip: s.settings,
            onPressed: () => context.push('/settings'),
            icon: const Icon(Icons.tune_rounded),
          ),
          const SizedBox(width: 16),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openNew,
        icon: const Icon(Icons.add_rounded),
        label: Text(s.add),
      ),
      body: SafeArea(
        child: SelectionArea(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1072),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 112),
                children: [
                  _Hero(count: count),
                  const SizedBox(height: 24),
                  if (hasRecords) ...[
                    TextField(
                      controller: _search,
                      onChanged: (value) =>
                          setState(() => query = value.trim()),
                      textInputAction: TextInputAction.search,
                      decoration: InputDecoration(
                        hintText: s.search,
                        prefixIcon: const Icon(Icons.search_rounded),
                        suffixIcon: query.isEmpty
                            ? null
                            : IconButton(
                                tooltip: s.clearSearch,
                                icon: const Icon(Icons.close_rounded),
                                onPressed: () {
                                  _search.clear();
                                  setState(() => query = '');
                                },
                              ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(99),
                          borderSide: BorderSide(color: colors.outlineVariant),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(99),
                          borderSide: BorderSide(color: colors.outlineVariant),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(99),
                          borderSide: BorderSide(
                            color: colors.primary,
                            width: 2,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _FilterChip(
                          label: '${s.all} · ${controller.records.length}',
                          icon: Icons.apps_rounded,
                          selected: filter == null,
                          onSelected: (_) => setState(() => filter = null),
                        ),
                        for (final status in WarrantyStatus.values)
                          _FilterChip(
                            label:
                                '${statusText(s, status)} · ${count[status] ?? 0}',
                            icon: StatusStyle.of(context, status).icon,
                            selected: filter == status,
                            onSelected: (selected) => setState(
                              () => filter = selected ? status : null,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 24),
                  ],
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 250),
                    child: KeyedSubtree(
                      key: ValueKey(
                        '${controller.loading}-${controller.issue}-'
                        '${visible.isEmpty}',
                      ),
                      child: _content(context, controller, visible, today),
                    ),
                  ),
                  const SizedBox(height: 28),
                  Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: colors.surfaceContainer,
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.lock_rounded,
                            size: 15,
                            color: colors.onSurfaceVariant,
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              s.local,
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _content(
    BuildContext context,
    VaultController controller,
    List<Warranty> visible,
    DateTime today,
  ) {
    final s = context.strings;
    final theme = Theme.of(context);
    if (controller.loading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 24),
        child: LinearProgressIndicator(),
      );
    }
    if (controller.issue case final issue?) {
      return EmptyState(
        title: issueText(s, issue),
        icon: Icons.cloud_off_rounded,
        tone: theme.colorScheme.error,
        action: FilledButton.tonalIcon(
          onPressed: controller.load,
          icon: const Icon(Icons.refresh_rounded),
          label: Text(s.retry),
        ),
      );
    }
    if (visible.isEmpty) {
      final empty = controller.records.isEmpty;
      return EmptyState(
        title: empty ? s.empty : s.noMatches,
        description: empty ? s.emptyHelp : null,
        icon: empty ? Icons.shield_moon_outlined : Icons.search_off_rounded,
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Flexible(
              child: Text(
                s.portfolio,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleLarge,
              ),
            ),
            const SizedBox(width: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 2),
              decoration: BoxDecoration(
                color: theme.colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(99),
              ),
              child: Text(
                '${visible.length}',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: theme.colorScheme.onPrimaryContainer,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final columns = width >= 980 ? 3 : (width >= 640 ? 2 : 1);
            const gap = 14.0;
            return Wrap(
              spacing: gap,
              runSpacing: gap,
              children: [
                for (final record in visible)
                  SizedBox(
                    width: (width - (columns - 1) * gap) / columns,
                    child: _WarrantyCard(record: record, today: today),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero({required this.count});
  final Map<WarrantyStatus, int> count;

  @override
  Widget build(BuildContext context) {
    final s = context.strings;
    final theme = Theme.of(context);
    final palette = VaultPalette.of(context);
    final onHero = palette.onHero;
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        gradient: palette.heroGradient,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -40,
            top: -50,
            child: _Glow(size: 180, color: onHero.withValues(alpha: 0.10)),
          ),
          Positioned(
            right: 60,
            bottom: -70,
            child: _Glow(size: 140, color: onHero.withValues(alpha: 0.07)),
          ),
          Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.title,
                  style: theme.textTheme.headlineMedium?.copyWith(
                    color: onHero,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  s.introduction,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: onHero.withValues(alpha: 0.85),
                  ),
                ),
                const SizedBox(height: 22),
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: _StatTile(
                          value: count[WarrantyStatus.active] ?? 0,
                          label: s.active,
                          icon: Icons.verified_outlined,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _StatTile(
                          value: count[WarrantyStatus.expiring] ?? 0,
                          label: s.expiringShort,
                          icon: Icons.schedule_rounded,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _StatTile(
                          value: count[WarrantyStatus.expired] ?? 0,
                          label: s.expired,
                          icon: Icons.history_toggle_off_rounded,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Glow extends StatelessWidget {
  const _Glow({required this.size, required this.color});
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(shape: BoxShape.circle, color: color),
  );
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.value,
    required this.label,
    required this.icon,
  });

  final int value;
  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final onHero = VaultPalette.of(context).onHero;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      decoration: BoxDecoration(
        color: onHero.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: onHero.withValues(alpha: 0.18)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: onHero.withValues(alpha: 0.9)),
          const SizedBox(height: 8),
          Text(
            '$value',
            style: theme.textTheme.headlineSmall?.copyWith(color: onHero),
          ),
          Text(
            label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelMedium?.copyWith(
              color: onHero.withValues(alpha: 0.85),
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onSelected,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final ValueChanged<bool> onSelected;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final foreground = selected ? colors.onPrimary : colors.onSurfaceVariant;
    return ChoiceChip(
      avatar: Icon(icon, size: 16, color: foreground),
      label: Text(label),
      labelStyle: Theme.of(context).chipTheme.labelStyle
          ?.copyWith(color: selected ? colors.onPrimary : colors.onSurface),
      side: BorderSide(
        color: selected ? colors.primary : colors.outlineVariant,
      ),
      selected: selected,
      onSelected: onSelected,
    );
  }
}

class _WarrantyCard extends StatelessWidget {
  const _WarrantyCard({required this.record, required this.today});

  final Warranty record;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final s = context.strings;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final status = record.statusOn(today);
    final style = StatusStyle.of(context, status);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
          ScaffoldMessenger.of(context).removeCurrentSnackBar();
          context.push('/warranty/${record.id}');
        },
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(width: 5, color: style.color),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          IconBadge(
                            icon: productIcon(record.product),
                            background: style.container,
                            color: style.color,
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  record.product,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.titleMedium,
                                ),
                                if (record.store.isNotEmpty) ...[
                                  const SizedBox(height: 2),
                                  Row(
                                    children: [
                                      Icon(
                                        Icons.storefront_outlined,
                                        size: 14,
                                        color: colors.onSurfaceVariant,
                                      ),
                                      const SizedBox(width: 4),
                                      Flexible(
                                        child: Text(
                                          record.store,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: theme.textTheme.bodySmall
                                              ?.copyWith(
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
                          if (record.hasReceipt)
                            Tooltip(
                              message: s.receipt,
                              child: Icon(
                                Icons.receipt_long_rounded,
                                size: 20,
                                color: colors.primary,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Divider(color: colors.outlineVariant),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Icon(
                            Icons.event_rounded,
                            size: 16,
                            color: colors.onSurfaceVariant,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            MaterialLocalizations.of(context)
                                .formatShortDate(record.expiresOn),
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Align(
                              alignment: AlignmentDirectional.centerEnd,
                              child: StatusPill(
                                status: status,
                                label: remainingText(s, record, today),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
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
