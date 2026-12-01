import 'package:flutter/foundation.dart';

import '../models/app_models.dart';
import 'dummy_data.dart';

class TenderDraftStore extends ChangeNotifier {
  TenderDraftStore();

  static final TenderDraftStore instance = TenderDraftStore();

  String invitationId = 'INV-CONTOH-003';
  String invitationTitle = 'Perabot bilik mesyuarat';
  String closingDate = '30 Okt 2026 · 12:00 tengah hari';
  String location = 'Shah Alam, Selangor';

  String specification = DummyData.specifications.first;
  int quantity = 50;
  double unitPrice = 23.00;
  final List<String> documents = <String>[];

  double get totalAmount => unitPrice * quantity;

  void setInvitation(Invitation invitation) {
    if (invitationId != invitation.id) {
      specification = DummyData.specifications.first;
      quantity = 50;
      unitPrice = 23.00;
      documents.clear();
    }
    invitationId = invitation.id;
    invitationTitle = invitation.title;
    closingDate = invitation.closingDate;
    location = invitation.location;
    notifyListeners();
  }

  void setInvitationIdFallback(String id) {
    if (id.trim().isEmpty) return;
    if (invitationId != id.trim()) {
      invitationId = id.trim();
      invitationTitle = 'Pelawaan $invitationId';
      notifyListeners();
    }
  }

  void updateSpec({
    required String spec,
    required int qty,
  }) {
    specification = spec;
    quantity = qty;
    notifyListeners();
  }

  void updatePrice(double price) {
    unitPrice = price;
    notifyListeners();
  }

  void addDocument(String fileName) {
    documents.add(fileName);
    notifyListeners();
  }

  void removeDocument(String fileName) {
    documents.remove(fileName);
    notifyListeners();
  }

  void reset() {
    specification = DummyData.specifications.first;
    quantity = 50;
    unitPrice = 23.00;
    documents.clear();
    notifyListeners();
  }
}