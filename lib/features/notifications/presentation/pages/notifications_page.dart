import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:opassage/core/api/dio_provider.dart';
import 'package:opassage/core/router/app_router.dart';
import 'package:opassage/core/theme/app_theme.dart';
import 'package:opassage/core/utils/toast_service.dart';
import 'package:opassage/core/widgets/detail_back_handler.dart';
import 'package:opassage/core/widgets/opasseur_header_surface.dart';
import 'package:opassage/features/notifications/domain/models/app_notification.dart';
import 'package:opassage/features/notifications/presentation/providers/notification_providers.dart';
import 'package:opassage/features/notifications/presentation/utils/host_notification_target.dart';
import 'package:opassage/shared/models/user_role.dart';

class NotificationsPage extends ConsumerStatefulWidget {
  const NotificationsPage({super.key});

  @override
  ConsumerState<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends ConsumerState<NotificationsPage> {
  final Set<String> _hiddenNotificationIds = {};
  bool _markingAllAsRead = false;

  void _openNotification(
    BuildContext context,
    WidgetRef ref,
    AppNotification notification,
  ) {
    if (!notification.isRead) {
      unawaited(_markNotificationAsRead(ref, notification.id));
    }

    final user = ref.read(sessionManagerProvider).currentUser;
    final isHost = user?.roles.contains(UserRole.hote) ?? false;

    if (isHost) {
      final target = hostNotificationTarget(notification);
      switch (target.destination) {
        case HostNotificationDestination.reservations:
          final filter = target.reservationFilter;
          context.go(AppRoutes.hoteReservationsNotificationPath(filter));
        case HostNotificationDestination.wallet:
          context.go(AppRoutes.hoteWalletNotificationPath());
        case HostNotificationDestination.none:
          context.go(AppRoutes.notifications);
      }
      return;
    }

    if (notification.referenceType == 'RESERVATION' &&
        notification.referenceId != null) {
      context.push(AppRoutes.orderDetailPath(notification.referenceId!));
    }
  }

  Future<void> _markNotificationAsRead(WidgetRef ref, String id) async {
    try {
      await ref.read(notificationRepositoryProvider).markAsRead(id);
      ref.invalidate(myNotificationsProvider);
      ref.invalidate(unreadNotificationCountProvider);
    } catch (_) {
      // La lecture sera resynchronisée au prochain rafraîchissement. Une
      // erreur réseau ne doit jamais empêcher l'ouverture de la destination.
    }
  }

  Future<bool> _confirmDelete(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Supprimer cette notification ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFE53935),
              foregroundColor: AppColors.white,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
    return confirmed ?? false;
  }

  void _deleteNotification(String id) {
    setState(() => _hiddenNotificationIds.add(id));
    ref.read(notificationRepositoryProvider).deleteNotification(id).then((_) {
      ref.invalidate(myNotificationsProvider);
      ref.invalidate(unreadNotificationCountProvider);
    }).catchError((Object error) {
      if (!mounted) return;
      setState(() => _hiddenNotificationIds.remove(id));
      ToastService.error(
        context,
        'Suppression impossible. Reessaie dans un instant.',
      );
    });
  }

  Future<void> _markAllAsRead() async {
    if (_markingAllAsRead) return;
    setState(() => _markingAllAsRead = true);
    try {
      await ref.read(notificationRepositoryProvider).markAllAsRead();
      ref.invalidate(myNotificationsProvider);
      ref.invalidate(unreadNotificationCountProvider);
      if (mounted) {
        ToastService.success(context, 'Toutes les notifications sont lues.');
      }
    } catch (_) {
      if (mounted) {
        ToastService.error(
          context,
          'Impossible de marquer les notifications comme lues.',
        );
      }
    } finally {
      if (mounted) setState(() => _markingAllAsRead = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final notificationsAsync = ref.watch(myNotificationsProvider);
    final user = ref.watch(sessionManagerProvider).currentUser;
    final isHost = user?.roles.contains(UserRole.hote) ?? false;
    if (isHost) {
      return _buildHostNotifications(
        context,
        notificationsAsync,
      );
    }

    return DetailBackHandler(
      fallbackRoute: AppRoutes.home,
      child: Scaffold(
        backgroundColor: const Color(0xFFF9F8FF),
        body: SafeArea(
          child: Column(
            children: [
              OpasseurHeaderSurface(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 28, 20, 42),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 48,
                        height: 48,
                        child: OutlinedButton(
                          onPressed: () => context.goBack(AppRoutes.home),
                          style: OutlinedButton.styleFrom(
                            padding: EdgeInsets.zero,
                            side: const BorderSide(
                                color: AppColors.primary, width: 2),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          child: const Icon(Icons.arrow_back_ios_new,
                              color: AppColors.primary, size: 20),
                        ),
                      ),
                      const SizedBox(width: 16),
                      const Expanded(
                        child: Text(
                          'Mes notifications',
                          style: TextStyle(
                            color: AppColors.primary,
                            fontSize: 23,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: () => ref.refresh(myNotificationsProvider.future),
                  color: AppColors.primary,
                  backgroundColor: AppColors.white,
                  child: notificationsAsync.when(
                    loading: () =>
                        const Center(child: CircularProgressIndicator()),
                    error: (_, __) => ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: const [
                        SizedBox(height: 120),
                        Center(
                          child: Text(
                            'Impossible de charger les notifications',
                            style: TextStyle(color: AppColors.textSecondary),
                          ),
                        ),
                      ],
                    ),
                    data: (notifications) {
                      final visibleNotifications = notifications
                          .where(
                            (notification) => !_hiddenNotificationIds
                                .contains(notification.id),
                          )
                          .toList(growable: false);
                      if (visibleNotifications.isEmpty) {
                        return ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          children: const [
                            SizedBox(height: 120),
                            Center(
                              child: Text(
                                "Aucune notification pour l'instant.",
                                style: TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        );
                      }
                      final hasUnread = visibleNotifications.any(
                        (notification) => !notification.isRead,
                      );
                      return ListView.separated(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(20, 0, 20, 48),
                        itemCount:
                            visibleNotifications.length + (hasUnread ? 1 : 0),
                        separatorBuilder: (_, __) => const SizedBox(height: 12),
                        itemBuilder: (context, i) {
                          if (hasUnread && i == 0) {
                            return _MarkAllReadButton(
                              loading: _markingAllAsRead,
                              onPressed: _markAllAsRead,
                            );
                          }
                          final notification =
                              visibleNotifications[i - (hasUnread ? 1 : 0)];
                          return Dismissible(
                            key: ValueKey('notification-${notification.id}'),
                            direction: DismissDirection.endToStart,
                            background: const SizedBox(),
                            secondaryBackground:
                                const _NotificationSwipeDeleteBackground(),
                            confirmDismiss: (_) => _confirmDelete(context),
                            onDismissed: (_) =>
                                _deleteNotification(notification.id),
                            child: _NotificationTile(
                              notification: notification,
                              onTap: () =>
                                  _openNotification(context, ref, notification),
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHostNotifications(
    BuildContext context,
    AsyncValue<List<AppNotification>> notificationsAsync,
  ) {
    return DetailBackHandler(
      fallbackRoute: AppRoutes.hoteHome,
      child: Scaffold(
        backgroundColor: const Color(0xFFF9F8FF),
        body: Column(
          children: [
            Container(
              height: 150,
              width: double.infinity,
              decoration: const BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.vertical(
                  bottom: Radius.circular(36),
                ),
              ),
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(34, 24, 28, 0),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 48,
                        height: 48,
                        child: OutlinedButton(
                          onPressed: () => context.go(AppRoutes.hoteHome),
                          style: OutlinedButton.styleFrom(
                            padding: EdgeInsets.zero,
                            side: const BorderSide(
                              color: AppColors.accent,
                              width: 2,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          child: const Icon(
                            Icons.arrow_back_ios_new,
                            color: AppColors.accent,
                            size: 22,
                          ),
                        ),
                      ),
                      const SizedBox(width: 18),
                      const Expanded(
                        child: Text(
                          'Mes notifications',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: AppColors.accent,
                            fontSize: 28,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: () => ref.refresh(myNotificationsProvider.future),
                color: AppColors.primary,
                backgroundColor: AppColors.white,
                child: notificationsAsync.when(
                  loading: () => const Center(
                    child: CircularProgressIndicator(color: AppColors.primary),
                  ),
                  error: (_, __) => _HostNotificationMessage(
                    icon: Icons.cloud_off_outlined,
                    message: 'Impossible de charger les notifications.',
                    onRetry: () => ref.invalidate(myNotificationsProvider),
                  ),
                  data: (notifications) {
                    final visibleNotifications = notifications
                        .where(
                            (item) => !_hiddenNotificationIds.contains(item.id))
                        .toList(growable: false);
                    if (visibleNotifications.isEmpty) {
                      return const _HostNotificationMessage(
                        icon: Icons.notifications_none,
                        message: 'Aucune notification pour le moment.',
                      );
                    }
                    final hasUnread = visibleNotifications.any(
                      (notification) => !notification.isRead,
                    );
                    return ListView.separated(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(20, 24, 20, 40),
                      itemCount:
                          visibleNotifications.length + (hasUnread ? 1 : 0),
                      separatorBuilder: (_, __) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        if (hasUnread && index == 0) {
                          return _MarkAllReadButton(
                            loading: _markingAllAsRead,
                            onPressed: _markAllAsRead,
                          );
                        }
                        final notification =
                            visibleNotifications[index - (hasUnread ? 1 : 0)];
                        return Dismissible(
                          key: ValueKey('host-notification-${notification.id}'),
                          direction: DismissDirection.endToStart,
                          background: const SizedBox(),
                          secondaryBackground:
                              const _NotificationSwipeDeleteBackground(),
                          confirmDismiss: (_) => _confirmDelete(context),
                          onDismissed: (_) =>
                              _deleteNotification(notification.id),
                          child: _HostNotificationTile(
                            notification: notification,
                            onTap: () =>
                                _openNotification(context, ref, notification),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

IconData _iconFor(String type) {
  switch (type) {
    case 'NEW_RESERVATION':
    case 'PENDING_RESERVATION_REMINDER':
      return Icons.workspace_premium_outlined;
    case 'RESERVATION_APPROVED':
      return Icons.key_outlined;
    case 'RESERVATION_CONFIRMED':
      return Icons.celebration_outlined;
    case 'RESERVATION_CANCELLED':
    case 'RESERVATION_EXPIRED':
      return Icons.cancel_outlined;
    case 'RESERVATION_COMPLETED':
      return Icons.task_alt_outlined;
    case 'PAYMENT_REMINDER':
    case 'DEPOSIT_RECEIVED':
    case 'PROMO_PAYMENT_RECEIVED':
      return Icons.payments_outlined;
    case 'CLIENT_ON_THE_WAY':
      return Icons.directions_car_outlined;
    case 'REFUND_PROCESSED':
    case 'REFUND_REQUESTED':
      return Icons.card_giftcard_outlined;
    case 'ACCESS_VALIDATED':
      return Icons.qr_code_scanner_outlined;
    case 'WITHDRAWAL_COMPLETED':
    case 'WITHDRAWAL_REJECTED':
      return Icons.account_balance_wallet_outlined;
    default:
      return Icons.notifications_outlined;
  }
}

class _NotificationTile extends StatelessWidget {
  final AppNotification notification;
  final VoidCallback onTap;

  const _NotificationTile({required this.notification, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final unread = !notification.isRead;

    return Material(
      color: unread ? const Color(0xFFF2EDFF) : AppColors.white,
      borderRadius: BorderRadius.circular(8),
      elevation: unread ? 2 : 0,
      shadowColor: AppColors.primary.withValues(alpha: 0.18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: unread
                  ? AppColors.primary.withValues(alpha: 0.34)
                  : AppColors.greyLight,
            ),
          ),
          child: _NotificationCardContent(
            notification: notification,
            icon: _iconFor(notification.type),
          ),
        ),
      ),
    );
  }
}

IconData _hostNotificationIcon(String type) {
  switch (type) {
    case 'NEW_RESERVATION':
    case 'PENDING_RESERVATION_REMINDER':
      return Icons.workspace_premium_outlined;
    case 'RESERVATION_CONFIRMED':
      return Icons.thumb_up_alt_outlined;
    case 'RESERVATION_MODIFIED':
      return Icons.edit_note_outlined;
    case 'CLIENT_ON_THE_WAY':
      return Icons.directions_car_outlined;
    case 'ACCESS_VALIDATED':
      return Icons.qr_code_scanner_outlined;
    case 'RESERVATION_COMPLETED':
      return Icons.task_alt_outlined;
    case 'RESERVATION_CANCELLED':
    case 'RESERVATION_EXPIRED':
      return Icons.cancel_outlined;
    case 'DEPOSIT_RECEIVED':
    case 'PROMO_PAYMENT_RECEIVED':
      return Icons.account_balance_wallet_outlined;
    case 'WITHDRAWAL_COMPLETED':
    case 'WITHDRAWAL_REJECTED':
      return Icons.account_balance_outlined;
    case 'REFUND_PROCESSED':
    case 'REFUND_REQUESTED':
      return Icons.currency_exchange_outlined;
    case 'ADMIN_BROADCAST':
      return Icons.campaign_outlined;
    default:
      return Icons.notifications_active_outlined;
  }
}

String _hostNotificationTime(DateTime createdAt) {
  final now = DateTime.now();
  final local = createdAt.toLocal();
  final difference = now.difference(local);
  if (difference.isNegative || difference.inMinutes < 1) {
    return 'À l’instant';
  }
  if (difference.inMinutes < 60) {
    return 'il y a ${difference.inMinutes} min';
  }
  if (difference.inHours < 24 && DateUtils.isSameDay(now, local)) {
    return 'il y a ${difference.inHours} heure${difference.inHours > 1 ? 's' : ''}';
  }
  final yesterday = now.subtract(const Duration(days: 1));
  if (DateUtils.isSameDay(yesterday, local)) return 'Hier';
  return DateFormat('d MMMM', 'fr_FR').format(local);
}

class _HostNotificationTile extends StatelessWidget {
  final AppNotification notification;
  final VoidCallback onTap;

  const _HostNotificationTile({
    required this.notification,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final unread = !notification.isRead;
    return Material(
      color: unread ? const Color(0xFFF2EDFF) : AppColors.white,
      borderRadius: BorderRadius.circular(8),
      elevation: unread ? 2 : 0,
      shadowColor: AppColors.primary.withValues(alpha: 0.18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: unread
                  ? AppColors.primary.withValues(alpha: 0.34)
                  : AppColors.greyLight,
            ),
          ),
          child: _NotificationCardContent(
            notification: notification,
            icon: _hostNotificationIcon(notification.type),
          ),
        ),
      ),
    );
  }
}

class _NotificationCardContent extends StatelessWidget {
  final AppNotification notification;
  final IconData icon;

  const _NotificationCardContent({
    required this.notification,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final unread = !notification.isRead;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: const BoxDecoration(
            color: AppColors.primary,
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: AppColors.accent, size: 25),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      notification.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: AppColors.primary,
                        fontSize: 16,
                        height: 1.2,
                        fontWeight: unread ? FontWeight.w900 : FontWeight.w700,
                      ),
                    ),
                  ),
                  if (unread) ...[
                    const SizedBox(width: 10),
                    Container(
                      width: 10,
                      height: 10,
                      margin: const EdgeInsets.only(top: 4),
                      decoration: const BoxDecoration(
                        color: AppColors.primary,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 6),
              Text(
                notification.message,
                style: TextStyle(
                  color: AppColors.primary.withValues(alpha: 0.82),
                  fontSize: 14,
                  height: 1.35,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                _hostNotificationTime(notification.createdAt),
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _MarkAllReadButton extends StatelessWidget {
  final bool loading;
  final VoidCallback onPressed;

  const _MarkAllReadButton({
    required this.loading,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerRight,
      child: TextButton.icon(
        onPressed: loading ? null : onPressed,
        icon: loading
            ? const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppColors.primary,
                ),
              )
            : const Icon(Icons.done_all, size: 19),
        label: Text(loading ? 'Mise à jour...' : 'Tout marquer comme lu'),
        style: TextButton.styleFrom(
          foregroundColor: AppColors.primary,
          textStyle: const TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
    );
  }
}

class _HostNotificationMessage extends StatelessWidget {
  final IconData icon;
  final String message;
  final VoidCallback? onRetry;

  const _HostNotificationMessage({
    required this.icon,
    required this.message,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        const SizedBox(height: 120),
        Icon(icon, size: 52, color: AppColors.primary),
        const SizedBox(height: 16),
        Center(
          child: Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.primary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        if (onRetry != null)
          Center(
            child: TextButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Réessayer'),
            ),
          ),
      ],
    );
  }
}

class _NotificationSwipeDeleteBackground extends StatelessWidget {
  const _NotificationSwipeDeleteBackground();

  @override
  Widget build(BuildContext context) {
    return Container(
      alignment: Alignment.centerRight,
      padding: const EdgeInsets.only(right: 24),
      decoration: BoxDecoration(
        color: const Color(0xFFE53935),
        borderRadius: BorderRadius.circular(14),
      ),
      child: const Icon(Icons.delete_outline, color: AppColors.white, size: 26),
    );
  }
}
