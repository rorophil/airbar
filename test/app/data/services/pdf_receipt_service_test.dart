import 'package:airbar/app/data/services/pdf_receipt_service.dart';
import 'package:airbar/app/modules/cashier/controllers/cashier_controller.dart';
import 'package:airbar_backend_client/airbar_backend_client.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/widgets.dart' as pw;

void main() {
  final now = DateTime(2026, 11, 27, 12);

  test('génère un PDF de reçu avec un article et sans accès réseau', () async {
    final product = Product(
      id: 8,
      name: 'Bière',
      price: 0,
      categoryId: 1,
      createdAt: now,
      updatedAt: now,
    );
    final portion = ProductPortion(
      id: 3,
      productId: 8,
      name: '50 cl',
      quantity: 0.5,
      price: 2.5,
      createdAt: now,
      updatedAt: now,
    );
    final service = PdfReceiptService(
      regularFontLoader: () async => pw.Font.helvetica(),
      boldFontLoader: () async => pw.Font.helveticaBold(),
    );

    final bytes = await service.generateReceipt(
      transaction: Transaction(
        id: 42,
        userId: 5,
        type: TransactionType.cashSale,
        totalAmount: 5,
        timestamp: now,
        balanceAfter: 0,
        paymentMethod: PaymentMethod.cash,
      ),
      seller: User(
        id: 5,
        email: 'seller@example.invalid',
        passwordHash: '',
        role: UserRole.user,
        pin: '',
        firstName: 'Alex',
        lastName: 'Vendeur',
        createdAt: now,
        updatedAt: now,
      ),
      items: [CashSaleItem(product: product, quantity: 2, portion: portion)],
    );

    expect(bytes.take(4).toList(), [0x25, 0x50, 0x44, 0x46]);
    expect(bytes.length, greaterThan(100));
  });

  test('génère également un reçu sans article', () async {
    final service = PdfReceiptService(
      regularFontLoader: () async => pw.Font.helvetica(),
      boldFontLoader: () async => pw.Font.helveticaBold(),
    );

    final bytes = await service.generateReceipt(
      transaction: Transaction(
        id: 43,
        userId: 5,
        type: TransactionType.cashSale,
        totalAmount: 0,
        timestamp: now,
        balanceAfter: 0,
      ),
      seller: User(
        id: 5,
        email: 'seller@example.invalid',
        passwordHash: '',
        role: UserRole.user,
        pin: '',
        firstName: 'Alex',
        lastName: 'Vendeur',
        createdAt: now,
        updatedAt: now,
      ),
    );

    expect(bytes.take(4).toList(), [0x25, 0x50, 0x44, 0x46]);
  });
}
