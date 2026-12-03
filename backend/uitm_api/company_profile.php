<?php

require_once __DIR__ . '/api_bootstrap.php';

if ($_SERVER['REQUEST_METHOD'] !== 'GET') {
    apiRespond(405, ['success' => false, 'message' => 'Method not allowed']);
}

try {
    $pdo = apiDatabase();
    // CHANGED: Authenticate any valid user so admins can fetch the full vendor directory
    $user = apiRequireUser($pdo);

    // ADDED: Admin branch returns all registered company profiles sorted A–Z
    if ($user['role'] === 'admin') {
        $statement = $pdo->query(
            'SELECT id, name, registration_no, category, email, phone, address
             FROM company_profiles
             ORDER BY name ASC'
        );
        $profiles = $statement->fetchAll();
        foreach ($profiles as &$profile) {
            $profile['id'] = (int) $profile['id'];
        }
        unset($profile);

        echo json_encode(['success' => true, 'data' => $profiles]);
        exit;
    }

    // CHANGED: Explicit supplier guard (replaces earlier apiRequireSupplier() call)
    if ($user['role'] !== 'supplier' || $user['company_id'] === null) {
        apiRespond(403, ['success' => false, 'message' => 'Supplier access required']);
    }

    // UNCHANGED: Supplier single-company profile lookup
    $statement = $pdo->prepare(
        'SELECT id, name, registration_no, category, email, phone, address
         FROM company_profiles
         WHERE id = :company_id
         LIMIT 1'
    );
    $statement->execute(['company_id' => $user['company_id']]);
    $profile = $statement->fetch();

    if (!$profile) {
        apiRespond(404, ['success' => false, 'message' => 'Company profile not found']);
    }

    $profile['id'] = (int) $profile['id'];

    echo json_encode(['success' => true, 'data' => $profile]);
} catch (Throwable $error) {
    error_log($error->getMessage());
    apiRespond(500, ['success' => false, 'message' => 'Could not load company profile']);
}