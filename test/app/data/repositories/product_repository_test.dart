import 'package:airbar/app/core/constants/app_constants.dart';
import 'package:airbar/app/data/repositories/product_repository.dart';
import 'package:airbar/app/data/repositories/category_repository.dart';
import 'package:airbar/app/services/storage_service.dart';
import 'package:airbar_backend_client/airbar_backend_client.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import '../../test_support.dart';

class FakeProductRepository extends ProductRepository {
  FakeProductRepository(this.products);

  final List<Product> products;
  bool? refreshed;

  @override
  Future<List<dynamic>> getAllProducts({bool forceRefresh = false}) async {
    refreshed = forceRefresh;
    return products;
  }
}

void main() {
  late MemoryStorageService storage;
  final now = DateTime(2026);

  Product product(int id, String name, {required bool active}) => Product(
    id: id,
    name: name,
    price: 2,
    categoryId: 1,
    isActive: active,
    createdAt: now,
    updatedAt: now,
  );

  setUp(() {
    Get.testMode = true;
    storage = MemoryStorageService();
    Get.put<StorageService>(storage);
  });

  tearDown(() async {
    Get.reset();
    Get.testMode = false;
  });

  test(
    'retourne les produits actifs depuis le cache sans inclure les inactifs',
    () async {
      final active = product(1, 'Jus', active: true);
      final inactive = product(2, 'Ancien jus', active: false);
      storage.write(AppConstants.keyProducts, [active, inactive]);

      final result = await ProductRepository().getActiveProducts();

      expect(result, [active]);
    },
  );

  test('retourne les produits en cache sans appel serveur', () async {
    final cached = [product(1, 'Eau', active: true)];
    storage.write(AppConstants.keyProducts, cached);

    final result = await ProductRepository().getAllProducts();

    expect(result, cached);
  });

  test('désérialise les produits stockés en JSON', () async {
    final active = product(1, 'Jus', active: true);
    final inactive = product(2, 'Ancien jus', active: false);
    storage.write(AppConstants.keyProducts, [
      active.toJson(),
      inactive.toJson(),
    ]);

    final all = await ProductRepository().getAllProducts();
    final activeOnly = await ProductRepository().getActiveProducts();

    expect(all.map((item) => item.name), ['Jus', 'Ancien jus']);
    expect(activeOnly.map((item) => item.name), ['Jus']);
  });

  test(
    'filtre la liste complète lors du rafraîchissement des produits actifs',
    () async {
      final active = product(1, 'Jus', active: true);
      final inactive = product(2, 'Ancien jus', active: false);
      final repository = FakeProductRepository([active, inactive]);

      final result = await repository.getActiveProducts(forceRefresh: true);

      expect(result, [active]);
      expect(repository.refreshed, isTrue);
      expect(repository.products, [active, inactive]);
    },
  );

  test('retourne une catégorie demandée depuis le cache', () async {
    final category = ProductCategory(
      id: 3,
      name: 'Boissons',
      createdAt: now,
      updatedAt: now,
    );
    storage.write(AppConstants.keyCategories, [category]);

    final result = await CategoryRepository().getCategoryById(3);

    expect(result, category);
    expect(await CategoryRepository().getCategoryById(99), isNull);
  });

  test('désérialise les catégories stockées en JSON', () async {
    final category = ProductCategory(
      id: 3,
      name: 'Boissons',
      createdAt: now,
      updatedAt: now,
    );
    storage.write(AppConstants.keyCategories, [category.toJson()]);

    final result = await CategoryRepository().getCategoryById(3);

    expect(result.name, 'Boissons');
  });

  test('vide les caches produits et catégories', () async {
    storage
      ..write(AppConstants.keyProducts, [product(1, 'Eau', active: true)])
      ..write(AppConstants.keyCategories, []);

    await ProductRepository().clearCache();
    await CategoryRepository().clearCache();

    expect(storage.read(AppConstants.keyProducts), isNull);
    expect(storage.read(AppConstants.keyCategories), isNull);
  });
}
