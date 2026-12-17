<?php

require_once __DIR__ . '/api_bootstrap.php';

// 1. Allow both GET and POST
if (!in_array($_SERVER['REQUEST_METHOD'], ['GET', 'POST'], true)) {
    apiRespond(405, ['success' => false, 'message' => 'Method not allowed']);
}

try {
    $pdo = apiDatabase();
    $user = apiRequireUser($pdo);

    if ($user['role'] === 'admin') {
        // 2. Wrap admin GET in its own if-block so POST stays inside the admin guard
        if ($_SERVER['REQUEST_METHOD'] === 'GET') {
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

        // Admin POST: register a new supplier company + supplier login account
        $input = json_decode(file_get_contents('php://input'), true);
        if (!is_array($input)) {
            apiRespond(400, ['success' => false, 'message' => 'Invalid JSON body']);
        }
        if (($input['action'] ?? null) !== 'register_vendor') {
            apiRespond(422, ['success' => false, 'message' => 'Tindakan pendaftaran tidak sah']);
        }

        $name = trim((string) ($input['name'] ?? ''));
        $registrationNo = trim((string) ($input['registration_no'] ?? ''));
        $category = trim((string) ($input['category'] ?? ''));
        $email = trim((string) ($input['email'] ?? ''));
        $phone = trim((string) ($input['phone'] ?? ''));
        $address = trim((string) ($input['address'] ?? ''));
        $username = trim((string) ($input['username'] ?? ''));
        $password = (string) ($input['password'] ?? '');

        //updating vendor action with the address phone etc from the admin
        if ($action === 'update_vendor') {
            $companyId = isset($input['company_id']) && is_numeric($input['company_id'])
                ? (int) $input['company_id']
                : 0;
            $category = trim((string) ($input['category'] ?? ''));
            $email = trim((string) ($input['email'] ?? ''));
            $phone = trim((string) ($input['phone'] ?? ''));
            $address = trim((string) ($input['address'] ?? ''));
            $newPassword = (string) ($input['new_password'] ?? '');

            if ($companyId <= 0) {
                apiRespond(422, ['success' => false, 'message' => 'Pembekal tidak sah']);
            }
            if ($category === '') {
                apiRespond(422, ['success' => false, 'message' => 'Kategori diperlukan']);
            }
            if ($email !== '' && !filter_var($email, FILTER_VALIDATE_EMAIL)) {
                apiRespond(422, ['success' => false, 'message' => 'Format e-mel tidak sah']);
            }
            if ($newPassword !== '' && strlen($newPassword) < 6) {
                apiRespond(422, ['success' => false, 'message' => 'Kata laluan baharu mestilah sekurang-kurangnya 6 aksara']);
            }

            $pdo->beginTransaction();

            $check = $pdo->prepare('SELECT id, name, registration_no FROM company_profiles WHERE id = :id LIMIT 1 FOR UPDATE');
            $check->execute(['id' => $companyId]);
            $company = $check->fetch();

            if (!$company) {
                $pdo->rollBack();
                apiRespond(404, ['success' => false, 'message' => 'Profil syarikat tidak dijumpai']);
            }

            $updateCompany = $pdo->prepare(
                'UPDATE company_profiles
                 SET category = :category,
                     email = :email,
                     phone = :phone,
                     address = :address
                 WHERE id = :id'
            );
            $updateCompany->execute([
                'category' => $category,
                'email' => $email !== '' ? $email : null,
                'phone' => $phone !== '' ? $phone : null,
                'address' => $address !== '' ? $address : null,
                'id' => $companyId,
            ]);

            $passwordReset = false;
            if ($newPassword !== '') {
                $passwordHash = password_hash($newPassword, PASSWORD_DEFAULT);
                if ($passwordHash === false) {
                    throw new RuntimeException('Could not hash supplier password');
                }
                $updateUser = $pdo->prepare(
                    "UPDATE users
                     SET password = :password
                     WHERE company_id = :company_id AND role = 'supplier'"
                );
                $updateUser->execute([
                    'password' => $passwordHash,
                    'company_id' => $companyId,
                ]);
                $passwordReset = $updateUser->rowCount() > 0;
            }

            $pdo->commit();

            echo json_encode([
                'success' => true,
                'password_reset' => $passwordReset,
                'data' => [
                    'id' => (int) $company['id'],
                    'name' => $company['name'],
                    'registration_no' => $company['registration_no'],
                    'category' => $category,
                    'email' => $email !== '' ? $email : '-',
                    'phone' => $phone !== '' ? $phone : '-',
                    'address' => $address !== '' ? $address : '-',
                ],
            ]);
            exit;
        }

        if ($action !== 'register_vendor') {
            apiRespond(422, ['success' => false, 'message' => 'Tindakan pendaftaran tidak sah']);
        }

        if ($name === '' || $registrationNo === '' || $category === '' || $username === '' || $password === '') {
            apiRespond(422, ['success' => false, 'message' => 'Nama syarikat, no. SSM, kategori, nama pengguna dan kata laluan diperlukan']);
        }
        if (strlen($username) < 4 || strlen($username) > 50 || !preg_match('/^[a-zA-Z0-9._-]+$/', $username)) {
            apiRespond(422, ['success' => false, 'message' => 'Nama pengguna mestilah 4–50 aksara (huruf, nombor, ., _, -)']);
        }
        if (strlen($password) < 6) {
            apiRespond(422, ['success' => false, 'message' => 'Kata laluan mestilah sekurang-kurangnya 6 aksara']);
        }
        if ($email !== '' && !filter_var($email, FILTER_VALIDATE_EMAIL)) {
            apiRespond(422, ['success' => false, 'message' => 'Format e-mel tidak sah']);
        }

        $passwordHash = password_hash($password, PASSWORD_DEFAULT);
        if ($passwordHash === false) {
            throw new RuntimeException('Could not hash supplier password');
        }

        $pdo->beginTransaction();

        $dupSsm = $pdo->prepare('SELECT 1 FROM company_profiles WHERE registration_no = :reg LIMIT 1');
        $dupSsm->execute(['reg' => $registrationNo]);
        if ($dupSsm->fetchColumn()) {
            $pdo->rollBack();
            apiRespond(409, ['success' => false, 'message' => 'No. pendaftaran SSM telah didaftarkan']);
        }

        $dupUser = $pdo->prepare('SELECT 1 FROM users WHERE username = :username LIMIT 1');
        $dupUser->execute(['username' => $username]);
        if ($dupUser->fetchColumn()) {
            $pdo->rollBack();
            apiRespond(409, ['success' => false, 'message' => 'Nama pengguna telah digunakan']);
        }

        $insertCompany = $pdo->prepare(
            'INSERT INTO company_profiles (name, registration_no, category, email, phone, address)
             VALUES (:name, :registration_no, :category, :email, :phone, :address)'
        );
        $insertCompany->execute([
            'name' => $name,
            'registration_no' => $registrationNo,
            'category' => $category,
            'email' => $email !== '' ? $email : null,
            'phone' => $phone !== '' ? $phone : null,
            'address' => $address !== '' ? $address : null,
        ]);
        $companyId = (int) $pdo->lastInsertId();

        // Strictly force role = 'supplier' so admin accounts can never be created here
        $insertUser = $pdo->prepare(
            "INSERT INTO users (username, password, company_id, role)
             VALUES (:username, :password, :company_id, 'supplier')"
        );
        $insertUser->execute([
            'username' => $username,
            'password' => $passwordHash,
            'company_id' => $companyId,
        ]);
        $newUserId = (int) $pdo->lastInsertId();

        $insertWelcome = $pdo->prepare(
            "INSERT INTO notifications (user_id, title, body, time, unread)
             VALUES (:user_id, 'Akaun pembekal diaktifkan', :body, 'Baru sebentar tadi', 1)"
        );
        $insertWelcome->execute([
            'user_id' => $newUserId,
            'body' => "Selamat datang ke UniCurePlus, $name ($registrationNo).",
        ]);

        $pdo->commit();

        http_response_code(201);
        echo json_encode([
            'success' => true,
            'data' => [
                'id' => $companyId,
                'name' => $name,
                'registration_no' => $registrationNo,
                'category' => $category,
                'email' => $email !== '' ? $email : '-',
                'phone' => $phone !== '' ? $phone : '-',
                'address' => $address !== '' ? $address : '-',
                'username' => $username,
            ],
        ]);
        exit;
    }

    if ($_SERVER['REQUEST_METHOD'] !== 'GET') {
        apiRespond(405, ['success' => false, 'message' => 'Method not allowed']);
    }

    if ($user['role'] !== 'supplier' || $user['company_id'] === null) {
        apiRespond(403, ['success' => false, 'message' => 'Supplier access required']);
    }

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
    // 3. Roll back open transaction if an unexpected error occurs
    if (isset($pdo) && $pdo instanceof PDO && $pdo->inTransaction()) {
        $pdo->rollBack();
    }
    error_log($error->getMessage());
    apiRespond(500, ['success' => false, 'message' => 'Could not process company profile']);
}