import 'package:flutter/material.dart';

import '../features/warranties/domain/warranty.dart';
import '../l10n/app_localizations.dart';
import 'theme.dart';

/// The app mark: a shield on the brand gradient.
class VaultLogo extends StatelessWidget {
  const VaultLogo({this.size = 40, super.key});
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      gradient: VaultPalette.light.heroGradient,
      borderRadius: BorderRadius.circular(size * 0.32),
      boxShadow: [
        BoxShadow(
          color: VaultBrand.indigo.withValues(alpha: 0.35),
          blurRadius: size * 0.4,
          offset: Offset(0, size * 0.12),
        ),
      ],
    ),
    child: Icon(Icons.shield_outlined, color: Colors.white, size: size * 0.55),
  );
}

/// Colors and icon that represent a [WarrantyStatus].
class StatusStyle {
  const StatusStyle(this.color, this.container, this.icon);
  final Color color;
  final Color container;
  final IconData icon;

  factory StatusStyle.of(BuildContext context, WarrantyStatus status) {
    final palette = VaultPalette.of(context);
    return switch (status) {
      WarrantyStatus.active => StatusStyle(
        palette.success,
        palette.successContainer,
        Icons.verified_outlined,
      ),
      WarrantyStatus.expiring => StatusStyle(
        palette.warning,
        palette.warningContainer,
        Icons.schedule_rounded,
      ),
      WarrantyStatus.expired => StatusStyle(
        palette.danger,
        palette.dangerContainer,
        Icons.history_toggle_off_rounded,
      ),
    };
  }
}

/// Human friendly remaining time, such as "12 days left".
String remainingText(AppLocalizations s, Warranty record, DateTime today) {
  final days = record.expiresOn.difference(calendarDay(today)).inDays;
  if (days == 0) return s.expiresToday;
  return days > 0 ? s.daysLeft(days) : s.expiredAgo(-days);
}

/// A compact colored pill with the status icon and a label.
class StatusPill extends StatelessWidget {
  const StatusPill({required this.status, required this.label, super.key});
  final WarrantyStatus status;
  final String label;

  @override
  Widget build(BuildContext context) {
    final style = StatusStyle.of(context, status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: style.container,
        borderRadius: BorderRadius.circular(99),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(style.icon, size: 14, color: style.color),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelMedium
                  ?.copyWith(color: style.color, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

/// A rounded square with a tinted background, used as a leading icon.
class IconBadge extends StatelessWidget {
  const IconBadge({
    required this.icon,
    this.color,
    this.background,
    this.size = 44,
    super.key,
  });

  final IconData icon;
  final Color? color;
  final Color? background;
  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: background ?? colors.primaryContainer,
        borderRadius: BorderRadius.circular(size * 0.3),
      ),
      child: Icon(
        icon,
        size: size * 0.5,
        color: color ?? colors.onPrimaryContainer,
      ),
    );
  }
}

/// A card with an optional title row, used to group content on a page.
class SectionCard extends StatelessWidget {
  const SectionCard({
    required this.child,
    this.title,
    this.icon,
    this.subtitle,
    this.padding = const EdgeInsets.all(20),
    super.key,
  });

  final Widget child;
  final String? title;
  final IconData? icon;
  final String? subtitle;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: padding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (title case final heading?) ...[
              Row(
                children: [
                  if (icon case final symbol?) ...[
                    IconBadge(icon: symbol, size: 36),
                    const SizedBox(width: 12),
                  ],
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(heading, style: theme.textTheme.titleMedium),
                        if (subtitle case final help?)
                          Text(
                            help,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
            ],
            child,
          ],
        ),
      ),
    );
  }
}

/// A friendly centered message with a large icon, for empty and error states.
class EmptyState extends StatelessWidget {
  const EmptyState({
    required this.title,
    required this.icon,
    this.description,
    this.action,
    this.tone,
    super.key,
  });

  final String title;
  final IconData icon;
  final String? description;
  final Widget? action;
  final Color? tone;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = tone ?? theme.colorScheme.primary;
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 44, horizontal: 24),
        child: Column(
          children: [
            Container(
              width: 76,
              height: 76,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: color.withValues(alpha: 0.12),
              ),
              child: Icon(icon, size: 36, color: color),
            ),
            const SizedBox(height: 18),
            Text(
              title,
              style: theme.textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
            if (description case final message?) ...[
              const SizedBox(height: 8),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 360),
                child: Text(
                  message,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
            if (action case final button?) ...[
              const SizedBox(height: 16),
              button,
            ],
          ],
        ),
      ),
    );
  }
}

/// A label and value row used on the details page.
class InfoRow extends StatelessWidget {
  const InfoRow({
    required this.icon,
    required this.label,
    required this.value,
    super.key,
  });

  final IconData icon;
  final String label;
  final Widget value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          IconBadge(
            icon: icon,
            size: 40,
            background: theme.colorScheme.surfaceContainer,
            color: theme.colorScheme.onSurfaceVariant,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 2),
                DefaultTextStyle.merge(
                  style: theme.textTheme.titleSmall,
                  child: value,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Picks an icon that loosely matches a product name.
IconData productIcon(String product) {
  final name = product.toLowerCase();
  bool has(List<String> words) => words.any(name.contains);
  if (has(['phone', 'telefon', 'iphone', 'galaxy'])) {
    return Icons.smartphone_rounded;
  }
  if (has(['laptop', 'macbook', 'notebook', 'bilgisayar', 'computer', 'pc'])) {
    return Icons.laptop_mac_rounded;
  }
  if (has(['tv', 'televizyon', 'monitor', 'ekran'])) return Icons.tv_rounded;
  if (has(['camera', 'kamera', 'lens', 'fotoğraf', 'photo'])) {
    return Icons.photo_camera_outlined;
  }
  if (has(['headphone', 'kulaklık', 'airpods', 'speaker', 'hoparlör'])) {
    return Icons.headphones_rounded;
  }
  if (has(['watch', 'saat'])) return Icons.watch_outlined;
  if (has(['drill', 'matkap', 'tool', 'alet'])) return Icons.handyman_outlined;
  if (has(['fridge', 'buzdolabı', 'washing', 'çamaşır', 'bulaşık'])) {
    return Icons.kitchen_outlined;
  }
  if (has(['car', 'araba', 'oto', 'bike', 'bisiklet'])) {
    return Icons.directions_car_outlined;
  }
  if (has(['console', 'konsol', 'playstation', 'xbox', 'oyun'])) {
    return Icons.sports_esports_outlined;
  }
  return Icons.inventory_2_outlined;
}
