<?php

require_once __DIR__ . '/api_bootstrap.php';

// CHANGED: Allow POST requests in addition to GET for admin create/close actions
if (!in_array($_SERVER['REQUEST_METHOD'], ['GET', 'POST'], true)) {
    apiRespond(405, ['success' => false, 'message' => 'Method not allowed']);
}

try {
    $pdo = apiDatabase();
    // CHANGED: Authenticate any valid user first so we can branch by role ('admin' vs 'supplier')
    $user = apiRequireUser($pdo);

    // ADDED: Admin branch for listing, creating, and closing invitations
    if ($user['role'] === 'admin') {
        $adminInvitationSelect = "SELECT i.id,
                    i.title,
                    i.agency,
                    DATE_FORMAT(i.closing_date, '%d %b %Y · %H:%i') AS closing_date,
                    i.closing_date AS raw_closing_date,
                    i.location,
                    i.status,
                    COUNT(iv.id) AS invited_count,
                    SUM(CASE WHEN iv.eligibility_status = 'submitted' THEN 1 ELSE 0 END) AS submitted_count
             FROM invitations i
             LEFT JOIN invitation_vendors iv ON iv.invitation_id = i.id";

        // ADDED: Admin GET returns all invitations ordered by open status first, then nearest closing date
        if ($_SERVER['REQUEST_METHOD'] === 'GET') {
            $statement = $pdo->query(
                $adminInvitationSelect . "
                 GROUP BY i.id, i.title, i.agency, i.closing_date, i.location, i.status
                 ORDER BY CASE WHEN i.status = 'tutup' THEN 1 ELSE 0 END ASC,
                          i.closing_date ASC"
            );
            $invitations = $statement->fetchAll();

            foreach ($invitations as &$invitation) {
                $invitation['invited_count'] = (int) $invitation['invited_count'];
                $invitation['submitted_count'] = (int) $invitation['submitted_count'];
            }
            unset($invitation);

            echo json_encode(['success' => true, 'data' => $invitations]);
            exit;
        }

        // ADDED: Admin POST decodes JSON payload for 'create' or 'close' actions
        $input = json_decode(file_get_contents('php://input'), true);
        if (!is_array($input)) {
            apiRespond(400, ['success' => false, 'message' => 'Invalid JSON body']);
        }

        $action = $input['action'] ?? null;

        // ADDED: Publish a new invitation, assign selected vendors, and notify each supplier
        if ($action === 'create') {
            $title = trim((string) ($input['title'] ?? ''));
            $agency = trim((string) ($input['agency'] ?? ''));
            $location = trim((string) ($input['location'] ?? ''));
            $closingDateRaw = trim((string) ($input['closing_date'] ?? ''));
            $rawCompanyIds = $input['company_ids'] ?? [];

            if ($title === '' || $agency === '' || $location === '' || $closingDateRaw === '') {
                apiRespond(422, ['success' => false, 'message' => 'Semua maklumat pelawaan diperlukan']);
            }

            $closingDate = DateTime::createFromFormat('!Y-m-d H:i:s', $closingDateRaw)
                ?: DateTime::createFromFormat('!Y-m-d H:i', $closingDateRaw);
            if (!$closingDate) {
                apiRespond(422, ['success' => false, 'message' => 'Format tarikh tutup tidak sah']);
            }

            if (!is_array($rawCompanyIds) || empty($rawCompanyIds)) {
                apiRespond(422, ['success' => false, 'message' => 'Pilih sekurang-kurangnya satu pembekal']);
            }

            $companyIds = array_values(array_unique(array_filter(
                array_map('intval', $rawCompanyIds),
                static fn(int $id): bool => $id > 0
            )));
            if (empty($companyIds)) {
                apiRespond(422, ['success' => false, 'message' => 'Senarai pembekal tidak sah']);
            }

            $invitationId = 'INV-' . strtoupper(bin2hex(random_bytes(4)));

            $pdo->beginTransaction();

            $insertInv = $pdo->prepare(
                "INSERT INTO invitations (id, title, agency, closing_date, location, status)
                 VALUES (:id, :title, :agency, :closing_date, :location, 'baru')"
            );
            $insertInv->execute([
                'id' => $invitationId,
                'title' => $title,
                'agency' => $agency,
                'closing_date' => $closingDate->format('Y-m-d H:i:s'),
                'location' => $location,
            ]);

            $insertVendor = $pdo->prepare(
                "INSERT INTO invitation_vendors (invitation_id, company_id, eligibility_status)
                 VALUES (:invitation_id, :company_id, 'invited')"
            );
            foreach ($companyIds as $companyId) {
                $insertVendor->execute([
                    'invitation_id' => $invitationId,
                    'company_id' => $companyId,
                ]);
                apiNotifyCompanySuppliers(
                    $pdo,
                    $companyId,
                    'Pelawaan baharu diterima',
                    "$title · $agency"
                );
            }

            $createdQuery = $pdo->prepare(
                $adminInvitationSelect . ' WHERE i.id = :id GROUP BY i.id, i.title, i.agency, i.closing_date, i.location, i.status'
            );
            $createdQuery->execute(['id' => $invitationId]);
            $created = $createdQuery->fetch();
            $created['invited_count'] = (int) $created['invited_count'];
            $created['submitted_count'] = (int) $created['submitted_count'];

            $pdo->commit();

            http_response_code(201);
            echo json_encode(['success' => true, 'data' => $created]);
            exit;
        }

        // ADDED: Close an open invitation ('status = tutup')
        if ($action === 'close') {
            $invitationId = trim((string) ($input['invitation_id'] ?? ''));
            if ($invitationId === '') {
                apiRespond(422, ['success' => false, 'message' => 'ID pelawaan diperlukan']);
            }

            $pdo->beginTransaction();
            $check = $pdo->prepare('SELECT id, status FROM invitations WHERE id = :id LIMIT 1 FOR UPDATE');
            $check->execute(['id' => $invitationId]);
            $existing = $check->fetch();

            if (!$existing) {
                $pdo->rollBack();
                apiRespond(404, ['success' => false, 'message' => 'Pelawaan tidak dijumpai']);
            }
            if ($existing['status'] === 'tutup') {
                $pdo->rollBack();
                apiRespond(409, ['success' => false, 'message' => 'Pelawaan telah ditutup']);
            }

            $update = $pdo->prepare("UPDATE invitations SET status = 'tutup' WHERE id = :id");
            $update->execute(['id' => $invitationId]);

            $updatedQuery = $pdo->prepare(
                $adminInvitationSelect . ' WHERE i.id = :id GROUP BY i.id, i.title, i.agency, i.closing_date, i.location, i.status'
            );
            $updatedQuery->execute(['id' => $invitationId]);
            $updated = $updatedQuery->fetch();
            $updated['invited_count'] = (int) $updated['invited_count'];
            $updated['submitted_count'] = (int) $updated['submitted_count'];

            $pdo->commit();

            echo json_encode(['success' => true, 'data' => $updated]);
            exit;
        }

        apiRespond(422, ['success' => false, 'message' => 'Tindakan pelawaan tidak sah']);
    }

    // CHANGED: Explicit supplier guard (replaces earlier apiRequireSupplier() call)
    if ($user['role'] !== 'supplier' || $user['company_id'] === null) {
        apiRespond(403, ['success' => false, 'message' => 'Supplier access required']);
    }

    // ADDED: Block suppliers from calling POST on invitations.php
    if ($_SERVER['REQUEST_METHOD'] !== 'GET') {
        apiRespond(405, ['success' => false, 'message' => 'Method not allowed']);
    }

    // UNCHANGED: Supplier GET query for assigned invitations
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
    // ADDED: Roll back any open transaction on unexpected errors
    if (isset($pdo) && $pdo instanceof PDO && $pdo->inTransaction()) {
        $pdo->rollBack();
    }
    error_log($error->getMessage());
    apiRespond(500, ['success' => false, 'message' => 'Could not process invitations']);
}