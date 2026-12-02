import 'package:flutter/material.dart';
import '../models/app_models.dart';
import '../services/notifications_api.dart';

/// V14 - Notifikasi (Notifications)
class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key, this.notificationsApi});

  final NotificationsApi? notificationsApi;

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  late final NotificationsApi _api;
  List<AppNotification> _notifications = const [];
  bool _isLoading = true;
  bool _isMarkingAll = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _api = widget.notificationsApi ?? NotificationsApi();
    _loadNotifications();
  }

  Future<void> _loadNotifications() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final items = await _api.fetchNotifications();
      if (!mounted) return;
      setState(() {
        _notifications = items;
        _isLoading = false;
      });
    } on NotificationsApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _errorMessage = error.message;
        _isLoading = false;
      });
    }
  }

  Future<void> _markSingleAsRead(int index) async {
    final item = _notifications[index];
    if (!item.unread || item.id == null) return;

    // ADDED: Optimistically update read state in UI
    setState(() {
      _notifications = [
        for (int i = 0; i < _notifications.length; i++)
          if (i == index)
            AppNotification(
              id: item.id,
              title: item.title,
              body: item.body,
              time: item.time,
              unread: false,
            )
          else
            _notifications[i],
      ];
    });

    try {
      await _api.markAsRead(id: item.id);
    } on NotificationsApiException catch (error) {
      if (!mounted) return;
      // ADDED: Revert if API call fails
      setState(() {
        _notifications = [
          for (int i = 0; i < _notifications.length; i++)
            if (i == index) item else _notifications[i],
        ];
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message)),
      );
    }
  }

  Future<void> _markAllAsRead() async {
    if (_isMarkingAll) return;
    setState(() => _isMarkingAll = true);

    try {
      await _api.markAsRead(markAll: true);
      if (!mounted) return;
      setState(() {
        _notifications = [
          for (final item in _notifications)
            AppNotification(
              id: item.id,
              title: item.title,
              body: item.body,
              time: item.time,
              unread: false,
            ),
        ];
        _isMarkingAll = false;
      });
    } on NotificationsApiException catch (error) {
      if (!mounted) return;
      setState(() => _isMarkingAll = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hasUnread = _notifications.any((n) => n.unread);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifikasi'),
        // ADDED: Action button to mark all notifications as read
        actions: [
          if (!_isLoading && _errorMessage == null && hasUnread)
            TextButton(
              onPressed: _isMarkingAll ? null : _markAllAsRead,
              child: _isMarkingAll
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Tandakan semua dibaca'),
            ),
        ],
      ),
      body: _buildBody(theme),
    );
  }

  Widget _buildBody(ThemeData theme) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _errorMessage!,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: _loadNotifications,
                child: const Text('Cuba lagi'),
              ),
            ],
          ),
        ),
      );
    }

    if (_notifications.isEmpty) {
      return Center(
        child: Text(
          'Tiada notifikasi',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadNotifications,
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: _notifications.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          final item = _notifications[index];
          return Card(
            elevation: 0,
            color: item.unread
                ? theme.colorScheme.primaryContainer.withValues(alpha: 0.25)
                : theme.colorScheme.surfaceContainerLow,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: BorderSide(
                color: item.unread
                    ? theme.colorScheme.primary.withValues(alpha: 0.4)
                    : theme.colorScheme.outlineVariant,
              ),
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: item.unread ? () => _markSingleAsRead(index) : null,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 5),
                      child: Icon(
                        item.unread
                            ? Icons.circle
                            : Icons.notifications_none_rounded,
                        size: item.unread ? 10 : 20,
                        color: item.unread
                            ? theme.colorScheme.primary
                            : theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.title,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: item.unread
                                  ? FontWeight.w700
                                  : FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            item.body,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            item.time,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: theme.colorScheme.outline,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
