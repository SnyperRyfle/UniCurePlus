<?php

// ADDED: Supplier notifications endpoint (GET list, POST mark single/all as read)
require_once __DIR__ . '/api_bootstrap.php';

if (!in_array($_SERVER['REQUEST_METHOD'], ['GET', 'POST'], true)) {
    apiRespond(405, ['success' => false, 'message' => 'Method not allowed']);
}

try {
    $pdo = apiDatabase();
    $user = apiRequireSupplier($pdo);
    $userId = (int) $user['id'];

    // ADDED: Fetch all notifications belonging to the authenticated user
    if ($_SERVER['REQUEST_METHOD'] === 'GET') {
        $statement = $pdo->prepare(
            'SELECT id, title, body, time, unread
             FROM notifications
             WHERE user_id = :user_id
             ORDER BY created_at DESC, id DESC'
        );
        $statement->execute(['user_id' => $userId]);
        $notifications = $statement->fetchAll();

        foreach ($notifications as &$notification) {
            $notification['id'] = (int) $notification['id'];
            $notification['unread'] = (bool) $notification['unread'];
        }
        unset($notification);

        echo json_encode(['success' => true, 'data' => $notifications]);
        exit;
    }

    // ADDED: Mark all or a single notification as read
    $input = json_decode(file_get_contents('php://input'), true);
    if (!is_array($input)) {
        apiRespond(400, ['success' => false, 'message' => 'Invalid JSON body']);
    }

    if (isset($input['mark_all']) && $input['mark_all'] === true) {
        $updateAll = $pdo->prepare(
            'UPDATE notifications
             SET unread = 0
             WHERE user_id = :user_id AND unread = 1'
        );
        $updateAll->execute(['user_id' => $userId]);

        echo json_encode(['success' => true]);
        exit;
    }

    $notificationId = isset($input['id']) && is_numeric($input['id'])
        ? (int) $input['id']
        : 0;

    if ($notificationId <= 0) {
        apiRespond(422, ['success' => false, 'message' => 'Notification ID is required']);
    }

    $check = $pdo->prepare(
        'SELECT id FROM notifications WHERE id = :id AND user_id = :user_id LIMIT 1'
    );
    $check->execute([
        'id' => $notificationId,
        'user_id' => $userId,
    ]);

    if (!$check->fetch()) {
        apiRespond(404, ['success' => false, 'message' => 'Notification not found']);
    }

    $updateOne = $pdo->prepare(
        'UPDATE notifications
         SET unread = 0
         WHERE id = :id AND user_id = :user_id'
    );
    $updateOne->execute([
        'id' => $notificationId,
        'user_id' => $userId,
    ]);

    echo json_encode(['success' => true]);
} catch (Throwable $error) {
    error_log($error->getMessage());
    apiRespond(500, ['success' => false, 'message' => 'Could not process notifications']);
}