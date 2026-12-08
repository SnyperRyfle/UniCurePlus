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
        $adminOrderSelect = "SELECT o.id,
                    o.po_number,
                    o.tender_id,
                    o.company_id,
                    COALESCE(c.name, '-') AS company_name,
                    COALESCE(c.registration_no, '-') AS registration_number,
                    COALESCE(c.category, '-') AS category,
                    COALESCE(DATE_FORMAT(o.created_at, '%d %b %Y'), '-') AS created_date,
                    o.title,
                    o.agency,
                    o.quantity,
                    o.amount,
                    o.status
             FROM orders o
             LEFT JOIN company_profiles c ON c.id = o.company_id";

        if ($_SERVER['REQUEST_METHOD'] === 'GET') {
            $statement = $pdo->query(
                $adminOrderSelect . ' ORDER BY o.created_at DESC'
            );
            $orders = $statement->fetchAll();

            foreach ($orders as &$order) {
                $order['company_id'] = (int) $order['company_id'];
                $order['quantity'] = (int) $order['quantity'];
                $order['amount'] = (float) $order['amount'];
            }
            unset($order);

            echo json_encode(['success' => true, 'data' => $orders]);
            exit;
        }

        $input = json_decode(file_get_contents('php://input'), true);
        if (!is_array($input)) {
            apiRespond(400, ['success' => false, 'message' => 'Invalid JSON body']);
        }

        // ADDED: Handle admin delivery confirmation ('Diterima' -> 'Dihantar')
        if (($input['action'] ?? null) === 'deliver') {
            $orderId = isset($input['order_id']) && is_string($input['order_id'])
                ? trim($input['order_id'])
                : '';
            if ($orderId === '') {
                apiRespond(422, ['success' => false, 'message' => 'Order ID is required']);
            }

            $pdo->beginTransaction();
            $orderQuery = $pdo->prepare(
                'SELECT id, po_number, title, company_id, status
                 FROM orders
                 WHERE id = :order_id
                 LIMIT 1
                 FOR UPDATE'
            );
            $orderQuery->execute(['order_id' => $orderId]);
            $order = $orderQuery->fetch();

            if (!$order) {
                $pdo->rollBack();
                apiRespond(404, ['success' => false, 'message' => 'Order not found']);
            }
            if ($order['status'] !== 'Diterima') {
                $pdo->rollBack();
                apiRespond(409, [
                    'success' => false,
                    'message' => 'Order must be accepted before delivery confirmation',
                ]);
            }

            $update = $pdo->prepare(
                "UPDATE orders
                 SET status = 'Dihantar'
                 WHERE id = :order_id AND status = 'Diterima'"
            );
            $update->execute(['order_id' => $orderId]);
            if ($update->rowCount() !== 1) {
                $pdo->rollBack();
                apiRespond(409, ['success' => false, 'message' => 'Could not update delivery status']);
            }

            apiNotifyCompanySuppliers(
                $pdo,
                (int) $order['company_id'],
                'Penghantaran disahkan',
                "{$order['title']} ({$order['po_number']}) · Dihantar"
            );

            $updatedQuery = $pdo->prepare(
                $adminOrderSelect . ' WHERE o.id = :order_id'
            );
            $updatedQuery->execute(['order_id' => $orderId]);
            $updatedOrder = $updatedQuery->fetch();
            $updatedOrder['company_id'] = (int) $updatedOrder['company_id'];
            $updatedOrder['quantity'] = (int) $updatedOrder['quantity'];
            $updatedOrder['amount'] = (float) $updatedOrder['amount'];
            $pdo->commit();

            echo json_encode(['success' => true, 'data' => $updatedOrder]);
            exit;
        }

        if (($input['action'] ?? null) !== 'issue') {
            apiRespond(422, ['success' => false, 'message' => 'Invalid admin order action']);
        }

        $tenderId = isset($input['tender_id']) && is_string($input['tender_id'])
            ? trim($input['tender_id'])
            : '';
        $quantity = $input['quantity'] ?? null;
        if ($tenderId === '' || !is_int($quantity) || $quantity <= 0) {
            apiRespond(422, ['success' => false, 'message' => 'Invalid purchase order details']);
        }

        $poNumber = isset($input['po_number']) && is_string($input['po_number'])
            ? trim($input['po_number'])
            : '';
        if ($poNumber === '') {
            $poNumber = 'PO-' . strtoupper(bin2hex(random_bytes(4)));
        }
        if (strlen($poNumber) > 50) {
            apiRespond(422, ['success' => false, 'message' => 'PO number is too long']);
        }

        $pdo->beginTransaction();
        $tenderQuery = $pdo->prepare(
            "SELECT t.id, t.title, t.company_id, t.amount, t.status,
                    COALESCE(i.agency, 'UiTM Shah Alam') AS agency
             FROM tenders t
             LEFT JOIN invitations i ON i.id = t.invitation_id
             WHERE t.id = :tender_id
             LIMIT 1
             FOR UPDATE"
        );
        $tenderQuery->execute(['tender_id' => $tenderId]);
        $tender = $tenderQuery->fetch();

        if (!$tender) {
            $pdo->rollBack();
            apiRespond(404, ['success' => false, 'message' => 'Tender not found']);
        }
        if ($tender['status'] !== 'Berjaya') {
            $pdo->rollBack();
            apiRespond(409, ['success' => false, 'message' => 'Tender is not awarded']);
        }
        if ($tender['company_id'] === null) {
            $pdo->rollBack();
            apiRespond(409, ['success' => false, 'message' => 'Tender has no supplier company']);
        }

        $existingOrderQuery = $pdo->prepare(
            'SELECT 1
             FROM orders
             WHERE tender_id = :tender_id
             LIMIT 1'
        );
        $existingOrderQuery->execute(['tender_id' => $tenderId]);
        if ($existingOrderQuery->fetchColumn()) {
            $pdo->rollBack();
            apiRespond(409, [
                'success' => false,
                'message' => 'Purchase order already issued for this tender',
            ]);
        }

        $insert = $pdo->prepare(
            "INSERT INTO orders
                (id, po_number, tender_id, company_id, title, agency, quantity, amount, status)
             VALUES
                (:id, :po_number, :tender_id, :company_id, :title, :agency, :quantity, :amount, 'Pesanan baharu')"
        );
        $insert->execute([
            'id' => $poNumber,
            'po_number' => $poNumber,
            'tender_id' => $tenderId,
            'company_id' => $tender['company_id'],
            'title' => $tender['title'],
            'agency' => $tender['agency'],
            'quantity' => $quantity,
            'amount' => (float) $tender['amount'],
        ]);

        apiNotifyCompanySuppliers(
            $pdo,
            (int) $tender['company_id'],
            'Pesanan tempatan baharu',
            "{$tender['title']} · $poNumber"
        );

        $createdQuery = $pdo->prepare(
            $adminOrderSelect . ' WHERE o.id = :order_id'
        );
        $createdQuery->execute(['order_id' => $poNumber]);
        $createdOrder = $createdQuery->fetch();
        $createdOrder['company_id'] = (int) $createdOrder['company_id'];
        $createdOrder['quantity'] = (int) $createdOrder['quantity'];
        $createdOrder['amount'] = (float) $createdOrder['amount'];
        $pdo->commit();

        http_response_code(201);
        echo json_encode(['success' => true, 'data' => $createdOrder]);
        exit;
    }

    if ($user['role'] !== 'supplier' || $user['company_id'] === null) {
        apiRespond(403, ['success' => false, 'message' => 'Supplier access required']);
    }

    if ($_SERVER['REQUEST_METHOD'] === 'GET') {
        $statement = $pdo->prepare(
            'SELECT id, po_number, title, agency, quantity, amount, status
             FROM orders
             WHERE company_id = :company_id
             ORDER BY created_at DESC'
        );
        $statement->execute(['company_id' => $user['company_id']]);

        $orders = $statement->fetchAll();

        foreach ($orders as &$order) {
            $order['quantity'] = (int) $order['quantity'];
            $order['amount'] = (float) $order['amount'];
        }
        unset($order);

        echo json_encode(['success' => true, 'data' => $orders]);
        exit;
    }

    $input = json_decode(file_get_contents('php://input'), true);
    if (!is_array($input)) {
        http_response_code(400);
        echo json_encode(['success' => false, 'message' => 'Invalid JSON body']);
        exit;
    }

    $orderId = trim($input['order_id'] ?? '');
    if ($orderId === '') {
        http_response_code(422);
        echo json_encode(['success' => false, 'message' => 'Order ID is required']);
        exit;
    }

    $orderQuery = $pdo->prepare(
        'SELECT id, po_number, title, agency, quantity, amount, status
         FROM orders
         WHERE id = :order_id AND company_id = :company_id
         LIMIT 1'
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

    if ($order['status'] !== 'Pesanan baharu') {
        http_response_code(409);
        echo json_encode(['success' => false, 'message' => 'Order has already been accepted']);
        exit;
    }

    $update = $pdo->prepare(
        "UPDATE orders
         SET status = 'Diterima'
         WHERE id = :order_id
           AND company_id = :company_id
           AND status = 'Pesanan baharu'"
    );
    $update->execute([
        'order_id' => $orderId,
        'company_id' => $user['company_id'],
    ]);

    if ($update->rowCount() !== 1) {
        http_response_code(409);
        echo json_encode(['success' => false, 'message' => 'Order could not be accepted']);
        exit;
    }

    // ADDED: Notify admins when supplier accepts a Purchase Order
    apiNotifyAdmins(
        $pdo,
        'Pesanan diterima pembekal',
        "{$order['title']} ({$order['po_number']}) · Diterima"
    );

    $order['quantity'] = (int) $order['quantity'];
    $order['amount'] = (float) $order['amount'];
    $order['status'] = 'Diterima';

    echo json_encode(['success' => true, 'data' => $order]);
} catch (PDOException $error) {
    if (isset($pdo) && $pdo instanceof PDO && $pdo->inTransaction()) {
        $pdo->rollBack();
    }
    error_log($error->getMessage());
    if (
        isset($user) &&
        $user['role'] === 'admin' &&
        $error->getCode() === '23000'
    ) {
        apiRespond(409, ['success' => false, 'message' => 'PO number already exists']);
    }
    http_response_code(500);
    echo json_encode(['success' => false, 'message' => 'Could not process order']);
} catch (Throwable $error) {
    if (isset($pdo) && $pdo instanceof PDO && $pdo->inTransaction()) {
        $pdo->rollBack();
    }
    error_log($error->getMessage());
    http_response_code(500);
    echo json_encode(['success' => false, 'message' => 'Could not process order']);
}
