<?php

require_once __DIR__ . '/api_bootstrap.php';

if (!in_array($_SERVER['REQUEST_METHOD'], ['GET', 'POST'], true)) {
    http_response_code(405);
    echo json_encode(['success' => false, 'message' => 'Method not allowed']);
    exit;
}

try {
    $pdo = apiDatabase();
    $user = apiRequireUser($pdo);

    if ($user['role'] === 'admin') {
        $adminInvoiceSelect = "SELECT i.id,
                    i.invoice_no,
                    o.po_number AS order_ref,
                    o.company_id,
                    COALESCE(c.name, '-') AS company_name,
                    COALESCE(c.registration_no, '-') AS company_registration_no,
                    COALESCE(c.category, '-') AS category,
                    o.agency,
                    DATE_FORMAT(i.date, '%Y-%m-%d') AS date,
                    i.amount,
                    i.status
             FROM invoices i
             INNER JOIN orders o ON o.id = i.order_ref
             LEFT JOIN company_profiles c ON c.id = o.company_id";

        if ($_SERVER['REQUEST_METHOD'] === 'GET') {
            $statement = $pdo->query(
                $adminInvoiceSelect . ' ORDER BY i.created_at DESC'
            );
            $invoices = $statement->fetchAll();

            foreach ($invoices as &$invoice) {
                $invoice['company_id'] = (int) $invoice['company_id'];
                $invoice['amount'] = (float) $invoice['amount'];
            }
            unset($invoice);

            echo json_encode(['success' => true, 'data' => $invoices]);
            exit;
        }

        $input = json_decode(file_get_contents('php://input'), true);
        if (!is_array($input)) {
            apiRespond(400, ['success' => false, 'message' => 'Invalid JSON body']);
        }
        if (($input['action'] ?? null) !== 'mark_paid') {
            apiRespond(422, ['success' => false, 'message' => 'Invalid admin invoice action']);
        }

        $invoiceId = isset($input['invoice_id']) && is_string($input['invoice_id'])
            ? trim($input['invoice_id'])
            : '';
        if ($invoiceId === '') {
            apiRespond(422, ['success' => false, 'message' => 'Invoice ID is required']);
        }

        $pdo->beginTransaction();
        $invoiceQuery = $pdo->prepare(
            "SELECT i.id, i.invoice_no, i.amount, i.status,
                    o.company_id, o.po_number, o.agency,
                    COALESCE(c.name, '-') AS company_name
             FROM invoices i
             LEFT JOIN orders o ON o.id = i.order_ref
             LEFT JOIN company_profiles c ON c.id = o.company_id
             WHERE i.id = :invoice_id
             LIMIT 1
             FOR UPDATE"
        );
        $invoiceQuery->execute(['invoice_id' => $invoiceId]);
        $invoice = $invoiceQuery->fetch();

        if (!$invoice) {
            $pdo->rollBack();
            apiRespond(404, ['success' => false, 'message' => 'Invoice not found']);
        }
        if ($invoice['status'] !== 'Dihantar') {
            $pdo->rollBack();
            apiRespond(409, ['success' => false, 'message' => 'Invoice is not payable']);
        }
        if ($invoice['company_id'] === null) {
            $pdo->rollBack();
            apiRespond(409, ['success' => false, 'message' => 'Invoice has no supplier company']);
        }

        $update = $pdo->prepare(
            "UPDATE invoices
             SET status = 'Dibayar'
             WHERE id = :invoice_id AND status = 'Dihantar'"
        );
        $update->execute(['invoice_id' => $invoiceId]);
        if ($update->rowCount() !== 1) {
            $pdo->rollBack();
            apiRespond(409, ['success' => false, 'message' => 'Invoice is not payable']);
        }

        apiNotifyCompanySuppliers(
            $pdo,
            (int) $invoice['company_id'],
            'Invois telah dibayar',
            "{$invoice['invoice_no']} · RM" .
                number_format((float) $invoice['amount'], 2)
        );

        $updatedQuery = $pdo->prepare(
            $adminInvoiceSelect . ' WHERE i.id = :invoice_id'
        );
        $updatedQuery->execute(['invoice_id' => $invoiceId]);
        $updatedInvoice = $updatedQuery->fetch();
        $updatedInvoice['company_id'] = (int) $updatedInvoice['company_id'];
        $updatedInvoice['amount'] = (float) $updatedInvoice['amount'];
        $pdo->commit();

        echo json_encode(['success' => true, 'data' => $updatedInvoice]);
        exit;
    }

    if ($user['role'] !== 'supplier' || $user['company_id'] === null) {
        apiRespond(403, ['success' => false, 'message' => 'Supplier access required']);
    }

    if ($_SERVER['REQUEST_METHOD'] === 'GET') {
        $statement = $pdo->prepare(
            "SELECT i.id, i.invoice_no, o.po_number AS order_ref,
                    DATE_FORMAT(i.date, '%Y-%m-%d') AS date,
                    i.amount, i.status
             FROM invoices i
             INNER JOIN orders o ON o.id = i.order_ref
             WHERE o.company_id = :company_id
             ORDER BY i.created_at DESC"
        );
        $statement->execute(['company_id' => $user['company_id']]);
        $invoices = $statement->fetchAll();

        foreach ($invoices as &$invoice) {
            $invoice['amount'] = (float) $invoice['amount'];
        }
        unset($invoice);

        echo json_encode(['success' => true, 'data' => $invoices]);
        exit;
    }

    $input = json_decode(file_get_contents('php://input'), true);
    if (!is_array($input)) {
        http_response_code(400);
        echo json_encode(['success' => false, 'message' => 'Invalid JSON body']);
        exit;
    }

    $invoiceNo = trim($input['invoice_no'] ?? '');
    $orderId = trim($input['order_id'] ?? '');
    $invoiceDate = trim($input['date'] ?? '');
    $amount = $input['amount'] ?? null;

    if ($invoiceNo === '' || strlen($invoiceNo) > 50) {
        http_response_code(422);
        echo json_encode(['success' => false, 'message' => 'Invalid invoice number']);
        exit;
    }

    $date = DateTime::createFromFormat('!Y-m-d', $invoiceDate);
    if (!$date || $date->format('Y-m-d') !== $invoiceDate) {
        http_response_code(422);
        echo json_encode(['success' => false, 'message' => 'Date must use YYYY-MM-DD']);
        exit;
    }

    if (!is_numeric($amount) || !is_finite((float) $amount) || (float) $amount <= 0) {
        http_response_code(422);
        echo json_encode(['success' => false, 'message' => 'Amount must be greater than zero']);
        exit;
    }

    $orderQuery = $pdo->prepare(
        'SELECT id, po_number, amount
         FROM orders
         WHERE id = :order_id AND company_id = :company_id'
    );
    $orderQuery->execute([
        'order_id' => $orderId,
        'company_id' => $user['company_id'],
    ]);
    $order = $orderQuery->fetch();

    if (!$order) {
        http_response_code(404);
        echo json_encode(['success' => false, 'message' => 'Order not found']);
        exit;
    }

    if ((float) $amount > (float) $order['amount']) {
        http_response_code(422);
        echo json_encode(['success' => false, 'message' => 'Invoice amount exceeds order amount']);
        exit;
    }

    $invoiceId = 'API-' . bin2hex(random_bytes(12));

    $insert = $pdo->prepare(
        'INSERT INTO invoices (id, invoice_no, order_ref, date, amount, status)
         VALUES (:id, :invoice_no, :order_ref, :date, :amount, :status)'
    );
    $insert->execute([
        'id' => $invoiceId,
        'invoice_no' => $invoiceNo,
        'order_ref' => $order['id'],
        'date' => $invoiceDate,
        'amount' => (float) $amount,
        'status' => 'Dihantar',
    ]);

    http_response_code(201);
    echo json_encode([
        'success' => true,
        'data' => [
            'id' => $invoiceId,
            'invoice_no' => $invoiceNo,
            'order_ref' => $order['po_number'],
            'date' => $invoiceDate,
            'amount' => (float) $amount,
            'status' => 'Dihantar',
        ],
    ]);
} catch (PDOException $error) {
    if (isset($pdo) && $pdo instanceof PDO && $pdo->inTransaction()) {
        $pdo->rollBack();
    }
    error_log($error->getMessage());

    if ($error->getCode() === '23000') {
        http_response_code(409);
        echo json_encode(['success' => false, 'message' => 'Invoice number already exists']);
        exit;
    }

    http_response_code(500);
    echo json_encode(['success' => false, 'message' => 'Database request failed']);
} catch (Throwable $error) {
    if (isset($pdo) && $pdo instanceof PDO && $pdo->inTransaction()) {
        $pdo->rollBack();
    }
    error_log($error->getMessage());
    http_response_code(500);
    echo json_encode(['success' => false, 'message' => 'Could not create invoice']);
}
