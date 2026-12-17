<?php

require_once __DIR__ . '/api_bootstrap.php';

if (!in_array($_SERVER['REQUEST_METHOD'], ['POST', 'DELETE'], true)) {
    apiRespond(405, ['success' => false, 'message' => 'Method not allowed']);
}

try {
    $pdo = apiDatabase();

    if ($_SERVER['REQUEST_METHOD'] === 'POST') {
        $input = json_decode(file_get_contents('php://input'), true);
        if (!is_array($input)) {
            apiRespond(400, ['success' => false, 'message' => 'Invalid JSON body']);
        }
    //additional code for changing password for suppliers
    if (($input['action'] ?? null) === 'change_password') {
                $user = apiRequireUser($pdo);

                $currentPassword = isset($input['current_password']) && is_string($input['current_password'])
                    ? $input['current_password']
                    : '';
                $newPassword = isset($input['new_password']) && is_string($input['new_password'])
                    ? $input['new_password']
                    : '';

                if ($currentPassword === '' || $newPassword === '') {
                    apiRespond(422, ['success' => false, 'message' => 'Kata laluan semasa dan baharu diperlukan']);
                }
                if (strlen($newPassword) < 6) {
                    apiRespond(422, ['success' => false, 'message' => 'Kata laluan baharu mestilah sekurang-kurangnya 6 aksara']);
                }
                if (hash_equals($currentPassword, $newPassword)) {
                    apiRespond(422, ['success' => false, 'message' => 'Kata laluan baharu mesti berbeza daripada kata laluan semasa']);
                }

                $check = $pdo->prepare('SELECT password FROM users WHERE id = :id LIMIT 1');
                $check->execute(['id' => $user['id']]);
                $row = $check->fetch();

                $validCurrent = false;
                if ($row) {
                    $validCurrent = password_verify($currentPassword, $row['password'])
                        || hash_equals((string) $row['password'], $currentPassword);
                }

                if (!$row || !$validCurrent) {
                    apiRespond(401, ['success' => false, 'message' => 'Kata laluan semasa tidak tepat']);
                }

                $newHash = password_hash($newPassword, PASSWORD_DEFAULT);
                if ($newHash === false) {
                    throw new RuntimeException('Could not hash new password');
                }

                $update = $pdo->prepare('UPDATE users SET password = :password WHERE id = :id');
                $update->execute([
                    'password' => $newHash,
                    'id' => $user['id'],
                ]);

                echo json_encode([
                    'success' => true,
                    'message' => 'Kata laluan berjaya dikemas kini',
                ]);
                exit;
            }

        $username = isset($input['username']) && is_string($input['username'])
            ? trim($input['username'])
            : '';
        $password = isset($input['password']) && is_string($input['password'])
            ? $input['password']
            : '';

        if ($username === '' || $password === '') {
            apiRespond(422, ['success' => false, 'message' => 'Username and password are required']);
        }

        $statement = $pdo->prepare(
            'SELECT u.id, u.username, u.password, u.company_id, u.role, c.name AS company_name
             FROM users u
             LEFT JOIN company_profiles c ON c.id = u.company_id
             WHERE u.username = :username
             LIMIT 1'
        );
        $statement->execute(['username' => $username]);
        $user = $statement->fetch();

        $validPassword = false;
        $upgradePassword = false;
        if ($user) {
            $validPassword = password_verify($password, $user['password']);
            if (!$validPassword && hash_equals((string) $user['password'], $password)) {
                // Upgrade the plaintext demo seed the first time its account logs in.
                $validPassword = true;
                $upgradePassword = true;
            } elseif ($validPassword && password_needs_rehash($user['password'], PASSWORD_DEFAULT)) {
                $upgradePassword = true;
            }
        }

        if (!$user || !$validPassword) {
            apiRespond(401, ['success' => false, 'message' => 'Invalid username or password']);
        }

        if (
            ($user['role'] === 'supplier' && $user['company_id'] === null) ||
            ($user['role'] === 'admin' && $user['company_id'] !== null) ||
            !in_array($user['role'], ['supplier', 'admin'], true)
        ) {
            apiRespond(403, ['success' => false, 'message' => 'Supplier access required']);
        }

        if ($upgradePassword) {
            $passwordHash = password_hash($password, PASSWORD_DEFAULT);
            if ($passwordHash === false) {
                throw new RuntimeException('Could not hash user password');
            }
            $upgrade = $pdo->prepare('UPDATE users SET password = :password WHERE id = :id');
            $upgrade->execute(['password' => $passwordHash, 'id' => $user['id']]);
        }

        $pdo->prepare('DELETE FROM api_tokens WHERE expires_at <= NOW()')->execute();

        $token = bin2hex(random_bytes(32));
        $tokenHash = hash('sha256', $token);
        $insert = $pdo->prepare(
            'INSERT INTO api_tokens (token_hash, user_id, expires_at)
             VALUES (:token_hash, :user_id, DATE_ADD(NOW(), INTERVAL 12 HOUR))'
        );
        $insert->execute([
            'token_hash' => $tokenHash,
            'user_id' => $user['id'],
        ]);

        echo json_encode([
            'success' => true,
            'data' => [
                'token' => $token,
                'expires_in' => 43200,
                'user' => [
                    'id' => (int) $user['id'],
                    'username' => $user['username'],
                    'role' => $user['role'],
                    'company_id' => $user['company_id'] === null
                        ? null
                        : (int) $user['company_id'],
                    'company_name' => $user['role'] === 'admin'
                        ? 'Pentadbir UiTM'
                        : $user['company_name'],
                ],
            ],
        ]);
        exit;
    }

    $user = apiRequireUser($pdo);
    $delete = $pdo->prepare(
        'DELETE FROM api_tokens WHERE token_hash = :token_hash AND user_id = :user_id'
    );
    $delete->execute([
        'token_hash' => $user['token_hash'],
        'user_id' => $user['id'],
    ]);

    echo json_encode(['success' => true]);
} catch (Throwable $error) {
    error_log($error->getMessage());
    apiRespond(500, ['success' => false, 'message' => 'Authentication request failed']);
}
