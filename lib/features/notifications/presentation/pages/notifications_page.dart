import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:opassage/core/api/dio_provider.dart';
import 'package:opassage/core/router/app_router.dart';
import 'package:opassage/core/theme/app_theme.dart';
import 'package:opassage/core/utils/toast_service.dart';
import 'package:opassage/core/widgets/detail_back_handler.dart';
import 'package:opassage/features/notifications/domain/models/app_notification.dart';
import 'package:opassage/features/notifications/presentation/providers/notification_providers.dart';
import 'package:opassage/shared/models/user_role.dart';

final _notificationDateFormat = DateFormat('d MMM yyyy · HH:mm', 'fr_FR');

class NotificationsPage extends ConsumerStatefulWidget {
  const NotificationsPage({super.key});

  @override
  ConsumerState<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends ConsumerState<NotificationsPage> {
  final Set<String> _hiddenNotificationIds = {};

  // Notifications hôte liées à un mouvement d'argent (acompte reçu,
  // remboursement, retrait) — renvoient vers l'historique des
  // transactions (onglet Wallet), pas vers les réservations.
  static const _hoteWalletNotificationTypes = {
    'DEPOSIT_RECEIVED',
    'REFUND_PROCESSED',
    'WITHDRAWAL_COMPLETED',
    'WITHDRAWAL_REJECTED',
  };

  Future<void> _openNotification(
    BuildContext context,
    WidgetRef ref,
    AppNotification notification,
  ) async {
    if (!notification.isRead) {
      await ref
          .read(notificationRepositoryProvider)
          .markAsRead(notification.id);
      ref.invalidate(myNotificationsProvider);
      ref.invalidate(unreadNotificationCountProvider);
    }
    if (!context.mounted) return;

    final user = ref.read(sessionManagerProvider).currentUser;
    final isHost = user?.roles.contains(UserRole.hote) ?? false;

    if (isHost) {
      // Toutes les notifications hôte redirigent quelque part, quel
      // que soit leur referenceType (WITHDRAWAL, RESERVATION...) :
      // paiement/remboursement -> Wallet, tout le reste (nouvelle
      // commande, annulation, expiration...) -> Mes réservations.
      if (_hoteWalletNotificationTypes.contains(notification.type)) {
        context.go(AppRoutes.hoteWalletTab);
      } else {
        context.go(AppRoutes.hoteReservationsTab);
      }
      return;
    }

    if (notification.referenceType == 'RESERVATION' &&
        notification.referenceId != null) {
      context.push(AppRoutes.orderDetailPath(notification.referenceId!));
    }
  }

  Future<void> _markAllAsRead(WidgetRef ref) async {
    await ref.read(notificationRepositoryProvider).markAllAsRead();
    ref.invalidate(myNotificationsProvider);
    ref.invalidate(unreadNotificationCountProvider);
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

  @override
  Widget build(BuildContext context) {
    final notificationsAsync = ref.watch(myNotificationsProvider);
    final hasUnread = notificationsAsync.value?.any((n) => !n.isRead) ?? false;

    return DetailBackHandler(
      fallbackRoute: AppRoutes.home,
      child: Scaffold(
        backgroundColor: const Color(0xFFF5F3FB),
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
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
                        'Notifications',
                        style: TextStyle(
                          color: AppColors.primary,
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    if (hasUnread)
                      TextButton(
                        onPressed: () => _markAllAsRead(ref),
                        child: const Text(
                          'Tout marquer comme lu',
                          style: TextStyle(
                            color: AppColors.primary,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                  ],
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
                      return ListView.separated(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(20, 4, 20, 40),
                        itemCount: visibleNotifications.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (context, i) {
                          final notification = visibleNotifications[i];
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
}

IconData _iconFor(String type) {
  switch (type) {
    case 'NEW_RESERVATION':
    case 'RESERVATION_APPROVED':
    case 'RESERVATION_CONFIRMED':
      return Icons.event_available_outlined;
    case 'RESERVATION_CANCELLED':
    case 'RESERVATION_EXPIRED':
      return Icons.event_busy_outlined;
    case 'PAYMENT_REMINDER':
    case 'DEPOSIT_RECEIVED':
      return Icons.payments_outlined;
    case 'ACCESS_VALIDATED':
      return Icons.qr_code_scanner_outlined;
    case 'WITHDRAWAL_COMPLETED':
    case 'WITHDRAWAL_REJECTED':
      return Icons.account_balance_wallet_outlined;
    case 'REFUND_PROCESSED':
      return Icons.replay_outlined;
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

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: unread
              ? Border.all(color: AppColors.primary.withValues(alpha: 0.25))
              : null,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(_iconFor(notification.type),
                  color: AppColors.primary, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    notification.title,
                    style: TextStyle(
                      color: AppColors.primary,
                      fontSize: 14.5,
                      fontWeight: unread ? FontWeight.w800 : FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    notification.message,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 13,
                      height: 1.3,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _notificationDateFormat.format(notification.createdAt),
                    style: const TextStyle(
                      color: AppColors.grey,
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            if (unread)
              Container(
                margin: const EdgeInsets.only(left: 8, top: 4),
                width: 8,
                height: 8,
                decoration: const BoxDecoration(
                  color: AppColors.accent,
                  shape: BoxShape.circle,
                ),
              ),
          ],
        ),
      ),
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
