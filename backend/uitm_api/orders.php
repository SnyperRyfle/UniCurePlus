<?php

require_once __DIR__ . '/api_bootstrap.php';

if (!in_array($_SERVER['REQUEST_METHOD'], ['GET', 'POST'], true)) {
    http_response_code(405);
    echo json_encode(['success' => false, 'message' => 'Method not allowed']);
    exit;
}

try {
    $pdo = apiDatabase();
    $user = apiRequireSupplier($pdo);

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

    $order['quantity'] = (int) $order['quantity'];
    $order['amount'] = (float) $order['amount'];
    $order['status'] = 'Diterima';

    echo json_encode(['success' => true, 'data' => $order]);
} catch (Throwable $error) {
    error_log($error->getMessage());
    http_response_code(500);
    echo json_encode(['success' => false, 'message' => 'Could not process order']);
}
