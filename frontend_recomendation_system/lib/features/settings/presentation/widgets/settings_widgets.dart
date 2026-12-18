import 'package:flutter/material.dart';

import 'package:fe/core/theme/app_theme.dart';

class SettingsStatPill extends StatelessWidget {
  const SettingsStatPill({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
      decoration: AppDecorations.card(radius: 18),
      child: Column(
        children: <Widget>[
          Icon(icon, size: 20, color: AppColors.primary),
          const SizedBox(height: 6),
          Text(
            value,
            style: AppTextStyles.heading(
              fontSize: 19,
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.caption(
              fontSize: 11.5,
              color: AppColors.inkSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class SettingsQuickActionTile extends StatelessWidget {
  const SettingsQuickActionTile({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: AppDecorations.card(
            radius: 18,
            borderColor: AppColors.primaryBorder,
          ),
          child: Row(
            children: <Widget>[
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: AppColors.primary, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      title,
                      style: AppTextStyles.label(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: AppTextStyles.caption(
                        fontSize: 12,
                        color: AppColors.inkSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.primary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class SettingsSectionCard extends StatelessWidget {
  const SettingsSectionCard({
    super.key,
    required this.icon,
    required this.title,
    required this.child,
  });

  final IconData icon;
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: AppDecorations.card(radius: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 18, color: AppColors.primary),
              ),
              const SizedBox(width: 10),
              Text(
                title,
                style: AppTextStyles.heading(
                  fontSize: 16.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}

class SettingsInfoRow extends StatelessWidget {
  const SettingsInfoRow({
    super.key,
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          label,
          style: AppTextStyles.caption(
            fontSize: 12,
            color: AppColors.inkSecondary,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: AppTextStyles.body(
            fontSize: 13.5,
            fontWeight: FontWeight.w500,
            color: AppColors.ink,
          ),
        ),
      ],
    );
  }
}

class AiServiceTelemetryCard extends StatelessWidget {
  const AiServiceTelemetryCard({
    super.key,
    required this.aiHealth,
  });

  final Map<String, dynamic> aiHealth;

  String _formatDetectorLabel(String? raw) {
    final String key = (raw ?? '').trim().toLowerCase();
    switch (key) {
      case 'rfdetr':
        return 'RF-DETR-Medium v5';
      case 'rtdetr':
        return 'RT-DETR';
      default:
        return key.isEmpty ? 'Chưa xác định' : raw!.toUpperCase();
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool online = aiHealth['online'] == true;
    final bool detectorLoaded = aiHealth['detector_loaded'] == true;
    final String detectorName = _formatDetectorLabel(
      aiHealth['active_detector']?.toString(),
    );
    final String llmProvider = (aiHealth['llm_provider'] ?? 'none')
        .toString()
        .trim();
    final String llmModel = (aiHealth['llm_model'] ?? '').toString().trim();
    final bool llmConfigured = aiHealth['llm_configured'] == true;
    final dynamic ragCount = aiHealth['rag_recipes_count'];
    final dynamic aiLatency = aiHealth['latency_ms'];

    final String llmSummary = (!llmConfigured || llmProvider == 'none')
        ? 'RAG Offline (Chế độ nội bộ)'
        : llmModel.isNotEmpty
        ? '$llmProvider • $llmModel'
        : llmProvider;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: online ? AppColors.primarySoft : AppColors.warningSoft,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: online ? AppColors.primaryBorder : AppColors.warningBorder,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(
                online
                    ? Icons.auto_awesome_rounded
                    : Icons.cloud_off_rounded,
                size: 18,
                color: online ? AppColors.primary : AppColors.warning,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  online
                      ? 'AI Service (Vision & RAG) đang hoạt động'
                      : 'AI Service đang ngoại tuyến (đã kích hoạt DB Fallback)',
                  style: AppTextStyles.label(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: online ? AppColors.primaryDark : AppColors.warning,
                  ),
                ),
              ),
              if (aiLatency != null)
                Text(
                  '${aiLatency}ms',
                  style: AppTextStyles.caption(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.inkSecondary,
                  ),
                ),
            ],
          ),
          if (online) ...<Widget>[
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: <Widget>[
                _StatusBadge(
                  icon: Icons.visibility_outlined,
                  label:
                      '$detectorName (${detectorLoaded ? 'Đã nạp' : 'Chưa nạp'})',
                  isHealthy: detectorLoaded,
                ),
                _StatusBadge(
                  icon: Icons.psychology_outlined,
                  label: llmSummary,
                  isHealthy: true,
                ),
                if (ragCount != null)
                  _StatusBadge(
                    icon: Icons.menu_book_outlined,
                    label: '$ragCount công thức RAG',
                    isHealthy: true,
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({
    required this.icon,
    required this.label,
    required this.isHealthy,
  });

  final IconData icon;
  final String label;
  final bool isHealthy;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isHealthy ? AppColors.primaryBorder : AppColors.warningBorder,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(
            icon,
            size: 13,
            color: isHealthy ? AppColors.primary : AppColors.warning,
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: AppTextStyles.caption(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: isHealthy ? AppColors.primaryDark : AppColors.warning,
            ),
          ),
        ],
      ),
    );
  }
}
