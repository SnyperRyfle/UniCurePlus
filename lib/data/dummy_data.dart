import '../models/app_models.dart';

/// Static dummy data used across all screens (no backend wiring).
class DummyData {
  DummyData._();

  static const CompanyProfile company = CompanyProfile(
    name: 'Pembekal Mantap Sdn. Bhd.',
    registrationNo: '201901234567 (1234567-A)',
    category: 'Bekalan pejabat & percetakan',
    email: 'penjual@contoh.com',
    phone: '03-1234 5678',
    address: 'No. 12, Jalan Perindustrian 4,\n40000 Shah Alam, Selangor',
  );

  static const List<Invitation> invitations = [
    Invitation(
      id: 'INV-CONTOH-001',
      title: 'Bekalan kertas A4',
      agency: 'UiTM Shah Alam',
      closingDate: '18 Oct 2026 · 12:00 noon',
      location: 'Shah Alam, Selangor',
      status: InvitationStatus.baru,
    ),
    Invitation(
      id: 'INV-CONTOH-002',
      title: 'Toner pencetak',
      agency: 'UiTM Puncak Alam',
      closingDate: '22 Oct 2026 · 5:00 pm',
      location: 'Puncak Alam, Selangor',
      status: InvitationStatus.baru,
    ),
    Invitation(
      id: 'INV-CONTOH-003',
      title: 'Perabot bilik mesyuarat',
      agency: 'UiTM Shah Alam',
      closingDate: '30 Oct 2026 · 12:00 noon',
      location: 'Shah Alam, Selangor',
      status: InvitationStatus.aktif,
    ),
    Invitation(
      id: 'INV-CONTOH-004',
      title: 'Perkhidmatan penyelenggaraan penyaman udara',
      agency: 'UiTM Dengkil',
      closingDate: '05 Oct 2026 · closed',
      location: 'Dengkil, Selangor',
      status: InvitationStatus.tutup,
    ),
  ];

  static const List<Tender> tenders = [
    Tender(
      id: 'TWR-CONTOH-011',
      title: 'Bekalan kertas A4',
      submittedDate: '14 Okt 2026',
      amount: 2308.00,
      status: 'Dihantar',
    ),
    Tender(
      id: 'TWR-CONTOH-010',
      title: 'Toner pencetak',
      submittedDate: '10 Okt 2026',
      amount: 1800.00,
      status: 'Dihantar',
    ),
    Tender(
      id: 'TWR-CONTOH-009',
      title: 'Perabot bilik mesyuarat',
      submittedDate: '-',
      amount: 0.00,
      status: 'Draf',
    ),
  ];

  static const List<Order> orders = [
    Order(
      id: 'PO-CONTOH-018',
      poNumber: 'PO-CONTOH-018',
      title: 'Toner pencetak',
      agency: 'UiTM Puncak Alam',
      quantity: 6,
      amount: 1800.00,
      status: 'Pesanan baharu',
    ),
    Order(
      id: 'PO-CONTOH-015',
      poNumber: 'PO-CONTOH-015',
      title: 'Bekalan kertas A4',
      agency: 'UiTM Shah Alam',
      quantity: 50,
      amount: 2308.00,
      status: 'Diterima',
    ),
  ];

  static const List<Invoice> invoices = [
    Invoice(
      id: 'INV-CONTOH-018',
      invoiceNo: 'INV-CONTOH-018',
      orderRef: 'PO-CONTOH-018',
      date: '14 Okt 2026',
      amount: 1800.00,
      status: 'Dihantar',
    ),
    Invoice(
      id: 'INV-CONTOH-015',
      invoiceNo: 'INV-CONTOH-015',
      orderRef: 'PO-CONTOH-015',
      date: '12 Okt 2026',
      amount: 2308.00,
      status: 'Dibayar',
    ),
  ];

  static const List<AppNotification> notifications = [
    AppNotification(
      title: 'New invitation received',
      body: 'Bekalan kertas A4 · UiTM Shah Alam',
      time: '2 hours ago',
      unread: true,
    ),
    AppNotification(
      title: 'Your tender has been submitted',
      body: 'Toner pencetak · TWR-CONTOH-010',
      time: 'Yesterday',
      unread: true,
    ),
    AppNotification(
      title: 'New local order',
      body: 'Toner pencetak · PO-CONTOH-018',
      time: '2 days ago',
    ),
    AppNotification(
      title: 'Invoice paid',
      body: 'INV-CONTOH-015 · RM2,308.00',
      time: '3 days ago',
    ),
  ];

  static const List<TimelineStep> orderTimeline = [
    TimelineStep(
      title: 'Order issued',
      subtitle: '12 Okt 2026 · 09:15 pagi',
      done: true,
    ),
    TimelineStep(
      title: 'Order accepted by supplier',
      subtitle: '12 Okt 2026 · 10:40 pagi',
      done: true,
    ),
    TimelineStep(
      title: 'Delivery',
      subtitle: 'In progress',
      done: false,
    ),
    TimelineStep(
      title: 'Receipt by UiTM',
      subtitle: 'Pending confirmation',
      done: false,
    ),
  ];

  static const List<TimelineStep> invoiceTimeline = [
    TimelineStep(
      title: 'Invoice prepared',
      subtitle: '14 Okt 2026',
      done: true,
    ),
    TimelineStep(
      title: 'Invoice submitted',
      subtitle: '14 Okt 2026',
      done: true,
    ),
    TimelineStep(
      title: 'Financial review',
      subtitle: 'In progress',
      done: false,
    ),
    TimelineStep(
      title: 'Payment',
      subtitle: 'Pending',
      done: false,
    ),
  ];

  static const List<String> specifications = [
    'Select specification',
    'A4 paper 80gsm · white',
    'A4 paper 70gsm · white',
    'A4 paper 100gsm · premium',
  ];
}
