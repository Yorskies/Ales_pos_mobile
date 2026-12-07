import 'package:flutter/material.dart';
import 'package:mobile_pos/core/theme/app_theme.dart';

/// Kartu KPI ringkas bergaya `StatCard` ATLAS di `DashboardPage.jsx`.
class KpiCard extends StatelessWidget {
  const KpiCard({
    super.key,
    required this.title,
    required this.value,
    this.icon,
    this.subtitle,
    this.subtitleColor,
    this.valueColor,
    this.onTap,
  });

  final String title;
  final String value;
  final IconData? icon;
  final String? subtitle;
  final Color? subtitleColor;
  final Color? valueColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final atlas = AtlasColors.of(context);

    final content = Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: atlas.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: atlas.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.sectionLabel(atlas),
                ),
              ),
              if (icon != null)
                Icon(icon, size: 15, color: atlas.textMuted),
            ],
          ),
          const SizedBox(height: 10),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: AppTheme.monoStyle.copyWith(
                fontSize: 19,
                fontWeight: FontWeight.w700,
                color: valueColor ?? atlas.textPrimary,
              ),
            ),
          ),
          if (subtitle != null && subtitle!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              subtitle!,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: subtitleColor ?? atlas.textSecondary,
              ),
            ),
          ],
        ],
      ),
    );

    if (onTap == null) return content;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: content,
    );
  }
}
