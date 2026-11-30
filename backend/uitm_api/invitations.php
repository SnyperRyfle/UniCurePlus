<?php

require_once __DIR__ . '/api_bootstrap.php';

if ($_SERVER['REQUEST_METHOD'] !== 'GET') {
    http_response_code(405);
    echo json_encode(['success' => false, 'message' => 'Method not allowed']);
    exit;
}

try {
    $pdo = apiDatabase();
    $user = apiRequireSupplier($pdo);

    $statement = $pdo->prepare(
        "SELECT i.id,
                i.title,
                i.agency,
                DATE_FORMAT(i.closing_date, '%d %b %Y · %H:%i') AS closing_date,
                i.location,
                i.status,
                iv.eligibility_status
         FROM invitations i
         INNER JOIN invitation_vendors iv ON iv.invitation_id = i.id
         WHERE iv.company_id = :company_id
         ORDER BY i.closing_date ASC"
    );
    $statement->execute(['company_id' => $user['company_id']]);
    $invitations = $statement->fetchAll();

    echo json_encode(['success' => true, 'data' => $invitations]);
} catch (Throwable $error) {
    error_log($error->getMessage());
    http_response_code(500);
    echo json_encode(['success' => false, 'message' => 'Could not load invitations']);
}