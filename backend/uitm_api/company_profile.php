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
        'SELECT id, name, registration_no, category, email, phone, address
         FROM company_profiles
         WHERE id = :company_id
         LIMIT 1'
    );
    $statement->execute(['company_id' => $user['company_id']]);
    $profile = $statement->fetch();

    if (!$profile) {
        http_response_code(404);
        echo json_encode(['success' => false, 'message' => 'Company profile not found']);
        exit;
    }

    $profile['id'] = (int) $profile['id'];

    echo json_encode(['success' => true, 'data' => $profile]);
} catch (Throwable $error) {
    error_log($error->getMessage());
    http_response_code(500);
    echo json_encode(['success' => false, 'message' => 'Could not load company profile']);
}