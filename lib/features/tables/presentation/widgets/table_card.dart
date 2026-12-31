// lib/features/tables/presentation/widgets/table_card.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../domain/entities/restaurant_table.dart';
import '../../../../core/theme/app_colors.dart';

class TableCard extends StatefulWidget {
  final RestaurantTable table;
  final VoidCallback onTap;
  final Function(TableStatus) onStatusChange;

  const TableCard({
    super.key,
    required this.table,
    required this.onTap,
    required this.onStatusChange,
  });

  @override
  State<TableCard> createState() => _TableCardState();
}

class _TableCardState extends State<TableCard> {
  bool _pressed = false;

  RestaurantTable get table => widget.table;
  VoidCallback get onTap => widget.onTap;
  Function(TableStatus) get onStatusChange => widget.onStatusChange;

  Color _getStatusColor(TableStatus status) {
    switch (status) {
      case TableStatus.available:
        return AppColors.success;
      case TableStatus.occupied:
        return AppColors.primary;
      case TableStatus.reserved:
        return AppColors.secondary;
      case TableStatus.needsAttention:
        return AppColors.error;
      case TableStatus.cleaning:
        return Colors.blueAccent;
      case TableStatus.unknown:
      case TableStatus.projectionPending:
      case TableStatus.recovering:
        return Colors.grey;
    }
  }

  String _getStatusLabel(TableStatus status) {
    switch (status) {
      case TableStatus.available:
        return 'Available';
      case TableStatus.occupied:
        return 'Occupied';
      case TableStatus.reserved:
        return 'Reserved';
      case TableStatus.needsAttention:
        return 'Alert';
      case TableStatus.cleaning:
        return 'Cleaning';
      case TableStatus.unknown:
        return 'Unknown';
      case TableStatus.projectionPending:
        return 'Pending';
      case TableStatus.recovering:
        return 'Recovering';
    }
  }

  @override
  Widget build(BuildContext context) {
    final statusColor = _getStatusColor(table.status);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final lightTint = Color.alphaBlend(statusColor.withValues(alpha: 0.09), Colors.white);

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: Listener(
        onPointerDown: (_) => setState(() => _pressed = true),
        onPointerUp: (_) {
          if (_pressed) setState(() => _pressed = false);
        },
        onPointerCancel: (_) {
          if (_pressed) setState(() => _pressed = false);
        },
        child: GestureDetector(
          onTap: () {
            HapticFeedback.lightImpact();
            onTap();
          },
          child: AnimatedScale(
            scale: (_pressed && !reduceMotion) ? 0.96 : 1.0,
            duration: Duration(milliseconds: reduceMotion ? 0 : (_pressed ? 90 : 180)),
            curve: _pressed ? Curves.easeOut : Curves.easeOutBack,
            child: AnimatedContainer(
              duration: Duration(milliseconds: reduceMotion ? 0 : 240),
              curve: Curves.easeOutCubic,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(22),
                border: Border.all(
                  color: statusColor.withValues(alpha: isDark ? 0.45 : 0.34),
                  width: 1.5,
                ),
                boxShadow: [
                  BoxShadow(
                    color: statusColor.withValues(alpha: _pressed ? 0.06 : 0.14),
                    blurRadius: _pressed ? 8 : 18,
                    offset: Offset(0, _pressed ? 3 : 8),
                  ),
                ],
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: isDark
                      ? [
                          AppColors.darkSurface,
                          AppColors.darkSurfaceCard,
                        ]
                      : [
                          Colors.white,
                          lightTint,
                        ],
                ),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(21),
            child: Stack(
              children: [
                // Top accent status glow
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  height: 4,
                  child: Container(color: statusColor),
                ),
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              table.label,
                              style: theme.textTheme.headlineMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                                fontSize: 22,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: statusColor.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (table.isPaymentRequested) ...[
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: AppColors.statusReady,
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: Text(
                                      table.customerPaymentIntent!.toUpperCase(),
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 9,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                ],
                                Container(
                                  width: 6,
                                  height: 6,
                                  decoration: BoxDecoration(
                                    color: statusColor,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  _getStatusLabel(table.status),
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: statusColor,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const Spacer(),
                      Row(
                        children: [
                          Icon(
                            Icons.people_alt_rounded,
                            size: 16,
                            color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'Seats: ${table.capacity}',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          // Dropdown / Quick Action status changer
                          Text(
                            table.activeOrderId != null ? 'Order Active' : 'No Order',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: table.activeOrderId != null
                                  ? AppColors.primary
                                  : (isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          PopupMenuButton<TableStatus>(
                            icon: Icon(
                              Icons.more_vert_rounded,
                              color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                            ),
                            onSelected: onStatusChange,
                            itemBuilder: (context) => TableStatus.values
                                .map((status) => PopupMenuItem(
                                      value: status,
                                      child: Text(_getStatusLabel(status)),
                                    ))
                                .toList(),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            ),
          ),
        ),
      ),
    ),
  )
        .animate()
        .fade(duration: 280.ms)
        .slideY(begin: 0.08, end: 0, duration: 280.ms, curve: Curves.easeOutCubic);
  }
}
