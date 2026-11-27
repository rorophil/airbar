import 'package:airbar/app/utils/product_stock.dart';
import 'package:airbar_backend_client/airbar_backend_client.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime(2026);
  Product product({bool bulk = false, double? capacity, double? remaining}) =>
      Product(
        name: 'Produit',
        price: 1,
        categoryId: 1,
        stockQuantity: 3,
        isBulkProduct: bulk,
        bulkTotalQuantity: capacity,
        currentUnitRemaining: remaining,
        createdAt: now,
        updatedAt: now,
      );

  test('calcule les unités et le reste du produit en vrac', () {
    expect(
      availableProductStock(product(bulk: true, capacity: 6, remaining: 0.5)),
      18.5,
    );
    expect(availableProductStock(product(bulk: true, capacity: 6)), 18);
  });

  test('utilise les unités pour un produit régulier ou sans capacité', () {
    expect(availableProductStock(product(capacity: 6, remaining: 1)), 3);
    expect(availableProductStock(product(bulk: true, remaining: 1)), 3);
  });
}
