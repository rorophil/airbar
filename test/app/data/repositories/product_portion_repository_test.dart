import 'package:airbar/app/data/repositories/product_portion_repository.dart';
import 'package:airbar_backend_client/airbar_backend_client.dart';
import 'package:flutter_test/flutter_test.dart';

class FakePortionRepository extends ProductPortionRepository {
  final calls = <int>[];
  int? failingId;

  @override
  Future<List<dynamic>> getProductPortions(
    int productId, {
    bool activeOnly = true,
  }) async {
    calls.add(productId);
    if (productId == failingId) throw StateError('chargement impossible');
    return [
      ProductPortion(
        id: productId,
        productId: productId,
        name: '25 cl',
        quantity: 0.25,
        price: 2,
        createdAt: DateTime(2026),
        updatedAt: DateTime(2026),
      ),
    ];
  }
}

void main() {
  final now = DateTime(2026);
  Product product(int? id, {bool bulk = true}) => Product(
    id: id,
    name: 'Produit',
    price: 1,
    categoryId: 1,
    isBulkProduct: bulk,
    createdAt: now,
    updatedAt: now,
  );

  test('charge uniquement les produits en vrac identifiés', () async {
    final repository = FakePortionRepository();
    final portions = <int, List<ProductPortion>>{};

    await repository.loadBulkProductPortions([
      product(1),
      product(2, bulk: false),
      product(null),
      product(3),
    ], portions);

    expect(repository.calls, [1, 3]);
    expect(portions.keys, [1, 3]);
    expect(portions[1]!.single.productId, 1);
  });

  test(
    'propage les erreurs en conservant les résultats déjà chargés',
    () async {
      final repository = FakePortionRepository()..failingId = 2;
      final portions = <int, List<ProductPortion>>{};

      await expectLater(
        repository.loadBulkProductPortions([product(1), product(2)], portions),
        throwsStateError,
      );
      expect(portions.keys, [1]);
    },
  );
}
