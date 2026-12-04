<?php

require_once __DIR__ . '/api_bootstrap.php';

if (!in_array($_SERVER['REQUEST_METHOD'], ['GET', 'POST'], true)) {
    apiRespond(405, ['success' => false, 'message' => 'Method not allowed']);
}

try {
    $pdo = apiDatabase();
    $user = apiRequireUser($pdo);

    if ($user['role'] === 'admin') {
        $adminTenderSelect = "SELECT t.id,
                    t.title,
                    t.invitation_id,
                    t.company_id,
                    COALESCE(c.name, '-') AS company_name,
                    COALESCE(c.registration_number, '-') AS registration_number,
                    COALESCE(c.category, '-') AS category,
                    COALESCE(i.agency, '-') AS agency,
                    COALESCE(DATE_FORMAT(t.submitted_date, '%d %b %Y'), '-') AS submitted_date,
                    t.amount,
                    t.status,
                    EXISTS(
                        SELECT 1 FROM orders o WHERE o.tender_id = t.id
                    ) AS has_order
             FROM tenders t
             LEFT JOIN company_profiles c ON c.id = t.company_id
             LEFT JOIN invitations i ON i.id = t.invitation_id";

        if ($_SERVER['REQUEST_METHOD'] === 'GET') {
            $statement = $pdo->query(
                $adminTenderSelect . "
                 WHERE t.status <> 'Draf'
                 ORDER BY t.created_at DESC"
            );
            $tenders = $statement->fetchAll();

            foreach ($tenders as &$tender) {
                $tender['company_id'] = (int) $tender['company_id'];
                $tender['amount'] = (float) $tender['amount'];
                $tender['has_order'] = (bool) $tender['has_order'];
            }
            unset($tender);

            echo json_encode(['success' => true, 'data' => $tenders]);
            exit;
        }

        $input = json_decode(file_get_contents('php://input'), true);
        if (!is_array($input)) {
            apiRespond(400, ['success' => false, 'message' => 'Invalid JSON body']);
        }
        if (($input['action'] ?? null) !== 'evaluate') {
            apiRespond(422, ['success' => false, 'message' => 'Invalid admin tender action']);
        }

        $tenderId = isset($input['tender_id']) && is_string($input['tender_id'])
            ? trim($input['tender_id'])
            : '';
        $status = isset($input['status']) && is_string($input['status'])
            ? trim($input['status'])
            : '';
        if ($tenderId === '' || !in_array($status, ['Berjaya', 'Tidak berjaya'], true)) {
            apiRespond(422, ['success' => false, 'message' => 'Invalid tender evaluation']);
        }

        $pdo->beginTransaction();
        $tenderQuery = $pdo->prepare(
            'SELECT id, title, status, company_id
             FROM tenders
             WHERE id = :tender_id
             LIMIT 1
             FOR UPDATE'
        );
        $tenderQuery->execute(['tender_id' => $tenderId]);
        $tender = $tenderQuery->fetch();

        if (!$tender) {
            $pdo->rollBack();
            apiRespond(404, ['success' => false, 'message' => 'Tender not found']);
        }
        if ($tender['status'] !== 'Dihantar') {
            $pdo->rollBack();
            apiRespond(409, ['success' => false, 'message' => 'Tender has already been evaluated']);
        }
        if ($tender['company_id'] === null) {
            $pdo->rollBack();
            apiRespond(409, ['success' => false, 'message' => 'Tender has no supplier company']);
        }

        $update = $pdo->prepare(
            "UPDATE tenders
             SET status = :status
             WHERE id = :tender_id AND status = 'Dihantar'"
        );
        $update->execute(['status' => $status, 'tender_id' => $tenderId]);
        if ($update->rowCount() !== 1) {
            $pdo->rollBack();
            apiRespond(409, ['success' => false, 'message' => 'Tender has already been evaluated']);
        }

        apiNotifyCompanySuppliers(
            $pdo,
            (int) $tender['company_id'],
            'Keputusan tawaran',
            "{$tender['title']} ({$tender['id']}) · $status"
        );

        $updatedQuery = $pdo->prepare(
            $adminTenderSelect . ' WHERE t.id = :tender_id'
        );
        $updatedQuery->execute(['tender_id' => $tenderId]);
        $updatedTender = $updatedQuery->fetch();
        $updatedTender['company_id'] = (int) $updatedTender['company_id'];
        $updatedTender['amount'] = (float) $updatedTender['amount'];
        $updatedTender['has_order'] = (bool) $updatedTender['has_order'];
        $pdo->commit();

        echo json_encode(['success' => true, 'data' => $updatedTender]);
        exit;
    }

    if ($user['role'] !== 'supplier' || $user['company_id'] === null) {
        apiRespond(403, ['success' => false, 'message' => 'Supplier access required']);
    }

    if ($_SERVER['REQUEST_METHOD'] === 'GET') {
        $statement = $pdo->prepare(
            "SELECT id,
                    title,
                    invitation_id,
                    COALESCE(DATE_FORMAT(submitted_date, '%d %b %Y'), '-') AS submitted_date,
                    amount,
                    status
             FROM tenders
             WHERE company_id = :company_id
             ORDER BY created_at DESC"
        );
        $statement->execute(['company_id' => $user['company_id']]);
        $tenders = $statement->fetchAll();

        foreach ($tenders as &$tender) {
            $tender['amount'] = (float) $tender['amount'];
        }
        unset($tender);

        echo json_encode(['success' => true, 'data' => $tenders]);
        exit;
    }

    // POST: create/submit a tender
    $input = json_decode(file_get_contents('php://input'), true);
    if (!is_array($input)) {
        apiRespond(400, ['success' => false, 'message' => 'Invalid JSON body']);
    }

    $invitationId = trim($input['invitation_id'] ?? '');
    $amount = $input['amount'] ?? null;
    $status = trim($input['status'] ?? 'Dihantar');

    if ($invitationId === '') {
        apiRespond(422, ['success' => false, 'message' => 'Invitation ID is required']);
    }

    if (!in_array($status, ['Dihantar', 'Draf'], true)) {
        apiRespond(422, ['success' => false, 'message' => 'Invalid tender status']);
    }

    if (!is_numeric($amount) || !is_finite((float) $amount) || (float) $amount <= 0) {
        apiRespond(422, ['success' => false, 'message' => 'Amount must be greater than zero']);
    }

    // Verify invitation is assigned to this supplier and still open
    $invQuery = $pdo->prepare(
        'SELECT i.id, i.title, i.status
         FROM invitations i
         INNER JOIN invitation_vendors iv ON iv.invitation_id = i.id
         WHERE i.id = :invitation_id AND iv.company_id = :company_id
         LIMIT 1'
    );
    $invQuery->execute([
        'invitation_id' => $invitationId,
        'company_id' => $user['company_id'],
    ]);
    $invitation = $invQuery->fetch();

    if (!$invitation) {
        apiRespond(404, ['success' => false, 'message' => 'Invitation not found']);
    }

    if ($invitation['status'] === 'tutup') {
        apiRespond(409, ['success' => false, 'message' => 'Invitation is already closed']);
    }

    $pdo->beginTransaction();

    $tenderId = 'TWR-' . strtoupper(bin2hex(random_bytes(4)));
    $submittedDateSql = $status === 'Dihantar' ? 'CURDATE()' : 'NULL';

    $insert = $pdo->prepare(
        "INSERT INTO tenders (id, title, invitation_id, company_id, submitted_date, amount, status)
         VALUES (:id, :title, :invitation_id, :company_id, $submittedDateSql, :amount, :status)"
    );
    $insert->execute([
        'id' => $tenderId,
        'title' => $invitation['title'],
        'invitation_id' => $invitation['id'],
        'company_id' => $user['company_id'],
        'amount' => (float) $amount,
        'status' => $status,
    ]);

    if ($status === 'Dihantar') {
        $updateVendor = $pdo->prepare(
            "UPDATE invitation_vendors
             SET eligibility_status = 'submitted'
             WHERE invitation_id = :invitation_id AND company_id = :company_id"
        );
        $updateVendor->execute([
            'invitation_id' => $invitation['id'],
            'company_id' => $user['company_id'],
        ]);
    
        // Alert admin dashboard of the newly submitted quote
        $formattedAmount = number_format((float) $amount, 2);
        apiNotifyAdmins(
            $pdo,
            'Tawaran baharu diterima',
            "{$invitation['title']} ($tenderId) · RM$formattedAmount"
        );
    }

    $pdo->commit();

    $formattedDate = $status === 'Dihantar' ? date('d M Y') : '-';
    http_response_code(201);
    echo json_encode([
        'success' => true,
        'data' => [
            'id' => $tenderId,
            'title' => $invitation['title'],
            'invitation_id' => $invitation['id'],
            'submitted_date' => $formattedDate,
            'amount' => (float) $amount,
            'status' => $status,
        ],
    ]);
} catch (Throwable $error) {
    if (isset($pdo) && $pdo instanceof PDO && $pdo->inTransaction()) {
        $pdo->rollBack();
    }
    error_log($error->getMessage());
    apiRespond(500, ['success' => false, 'message' => 'Could not process tender request']);
}