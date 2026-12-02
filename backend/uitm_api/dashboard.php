<?php

require_once __DIR__ . '/api_bootstrap.php';

if ($_SERVER['REQUEST_METHOD'] !== 'GET') {
    apiRespond(405, ['success' => false, 'message' => 'Method not allowed']);
}

try {
    $pdo = apiDatabase();
    $user = apiRequireUser($pdo);

    if ($user['role'] === 'admin') {
        $countQueries = [
            'active_invitations' => "SELECT COUNT(*)
                FROM invitations
                WHERE status <> 'tutup'",
            'submitted_tenders' => "SELECT COUNT(*)
                FROM tenders
                WHERE status = 'Dihantar'",
            'new_orders' => "SELECT COUNT(*)
                FROM orders
                WHERE status = 'Pesanan baharu'",
            'unpaid_invoices' => "SELECT COUNT(*)
                FROM invoices
                WHERE status <> 'Dibayar'",
        ];

        $counts = [];
        foreach ($countQueries as $name => $query) {
            $statement = $pdo->query($query);
            $counts[$name] = (int) $statement->fetchColumn();
        }
        $counts['unread_notifications'] = 0;

        $nearestQuery = $pdo->query(
            "SELECT id, title,
                    DATE_FORMAT(closing_date, '%d %b %Y · %H:%i') AS closing_date,
                    CASE LOWER(status)
                        WHEN 'baru' THEN 'Baru'
                        WHEN 'aktif' THEN 'Aktif'
                        ELSE 'Tutup'
                    END AS status
             FROM invitations
             WHERE status <> 'tutup'
             ORDER BY closing_date ASC
             LIMIT 1"
        );
        $nearestInvitation = $nearestQuery->fetch() ?: null;

        $activityQuery = $pdo->query(
            "SELECT type, id, title, status, reference, created_at, amount, invitation_id
             FROM (
                 SELECT 'tender' AS type,
                        id,
                        title,
                        status,
                        id AS reference,
                        created_at,
                        amount,
                        invitation_id
                 FROM tenders

                 UNION ALL

                 SELECT 'order' AS type,
                        id,
                        title,
                        status,
                        po_number AS reference,
                        created_at,
                        amount,
                        NULL AS invitation_id
                 FROM orders
             ) AS activities
             ORDER BY created_at DESC
             LIMIT 5"
        );
        $activities = $activityQuery->fetchAll();

        foreach ($activities as &$activity) {
            $activity['amount'] = (float) $activity['amount'];
        }
        unset($activity);

        echo json_encode([
            'success' => true,
            'data' => [
                'company' => [
                    'name' => 'Pentadbir UiTM',
                    'ssm_no' => 'ADMIN-UITM',
                ],
                'counts' => $counts,
                'nearest_invitation' => $nearestInvitation,
                'recent_activities' => $activities,
            ],
        ]);
        exit;
    }

    if ($user['role'] !== 'supplier' || $user['company_id'] === null) {
        apiRespond(403, ['success' => false, 'message' => 'Supplier access required']);
    }
    $companyId = $user['company_id'];
    //adding a capture authentication ID
    $userId = (int) $user['id'];

    $companyQuery = $pdo->prepare(
        'SELECT name, registration_no AS ssm_no
         FROM company_profiles
         WHERE id = :company_id
         LIMIT 1'
    );
    $companyQuery->execute(['company_id' => $companyId]);
    $company = $companyQuery->fetch();

    if (!$company) {
        apiRespond(404, ['success' => false, 'message' => 'Company profile not found']);
    }

    $countQueries = [
        'active_invitations' => "SELECT COUNT(DISTINCT i.id)
            FROM invitations i
            INNER JOIN invitation_vendors iv ON iv.invitation_id = i.id
            WHERE iv.company_id = :company_id AND i.status = 'aktif'",
        'submitted_tenders' => "SELECT COUNT(*)
            FROM tenders
            WHERE company_id = :company_id
              AND status IN ('Dihantar', 'Berjaya')",
        'new_orders' => "SELECT COUNT(*)
            FROM orders
            WHERE company_id = :company_id AND status = 'Pesanan baharu'",
        'unpaid_invoices' => "SELECT COUNT(*)
            FROM invoices i
            INNER JOIN orders o ON o.id = i.order_ref
            WHERE o.company_id = :company_id AND i.status <> 'Dibayar'",
    ];

    $counts = [];
    foreach ($countQueries as $name => $query) {
        $statement = $pdo->prepare($query);
        $statement->execute(['company_id' => $companyId]);
        $counts[$name] = (int) $statement->fetchColumn();
    }

    //counting unread notifications for the authenticated user
    $notifCountQuery = $pdo->prepare(
        'SELECT COUNT(*)
         FROM notifications
         WHERE user_id = :user_id AND unread = 1'
    );
    $notifCountQuery->execute(['user_id' => $userId]);
    $counts['unread_notifications'] = (int) $notifCountQuery->fetchColumn();

    //adding a fetch query for the nearest invitation closing date for the authenticated user
    $nearestQuery = $pdo->prepare(
        "SELECT i.id,
                i.title,
                DATE_FORMAT(i.closing_date, '%d %b %Y · %H:%i') AS closing_date,
                CASE LOWER(i.status)
                    WHEN 'baru' THEN 'Baru'
                    WHEN 'aktif' THEN 'Aktif'
                    ELSE 'Tutup'
                END AS status
         FROM invitations i
         INNER JOIN invitation_vendors iv ON iv.invitation_id = i.id
         WHERE iv.company_id = :company_id
           AND i.status <> 'tutup'
         ORDER BY i.closing_date ASC
         LIMIT 1"
    );
    $nearestQuery->execute(['company_id' => $companyId]);
    $nearestInvitation = $nearestQuery->fetch() ?: null;

    $activityQuery = $pdo->prepare(
        "SELECT type, id, title, status, reference, created_at, amount, invitation_id
         FROM (
             SELECT 'tender' AS type,
                    id,
                    title,
                    status,
                    id AS reference,
                    created_at,
                    amount,
                    invitation_id
             FROM tenders
             WHERE company_id = :tender_company_id

             UNION ALL

             SELECT 'order' AS type,
                    id,
                    title,
                    status,
                    po_number AS reference,
                    created_at,
                    amount,
                    NULL AS invitation_id
             FROM orders
             WHERE company_id = :order_company_id
         ) AS activities
         ORDER BY created_at DESC
         LIMIT 3"
    );
    $activityQuery->execute([
        'tender_company_id' => $companyId,
        'order_company_id' => $companyId,
    ]);
    $activities = $activityQuery->fetchAll();

    foreach ($activities as &$activity) {
        $activity['amount'] = (float) $activity['amount'];
    }
    unset($activity);

    echo json_encode([
        'success' => true,
        'data' => [
            'company' => $company,
            'counts' => $counts,
            'nearest_invitation' => $nearestInvitation,
            'recent_activities' => $activities,
        ],
    ]);
} catch (Throwable $error) {
    error_log($error->getMessage());
    apiRespond(500, ['success' => false, 'message' => 'Could not load dashboard']);
}
