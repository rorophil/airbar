import 'package:airbar/app/data/repositories/category_repository.dart';
import 'package:airbar/app/data/repositories/product_portion_repository.dart';
import 'package:airbar/app/data/repositories/product_repository.dart';
import 'package:airbar/app/modules/admin/products/controllers/product_form_controller.dart';
import 'package:airbar/app/services/storage_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import '../../../../test_support.dart';

class TestProductFormController extends ProductFormController {
  @override
  // ignore: must_call_super
  void onInit() {}
}

class TestProductRepository extends ProductRepository {}

class TestCategoryRepository extends CategoryRepository {}

class TestPortionRepository extends ProductPortionRepository {}

void main() {
  late ProductFormController controller;

  setUp(() {
    Get.testMode = true;
    Get.put<StorageService>(MemoryStorageService());
    Get.put<ProductRepository>(TestProductRepository());
    Get.put<CategoryRepository>(TestCategoryRepository());
    Get.put<ProductPortionRepository>(TestPortionRepository());
    controller = Get.put(TestProductFormController());
  });

  tearDown(() async {
    Get.reset();
    Get.testMode = false;
  });

  test('valide le nom et le stock entier positif ou nul', () {
    expect(controller.validateName(null), 'Nom requis');
    expect(controller.validateName('Repas'), isNull);
    expect(controller.validateStock(''), 'Quantité requise');
    expect(controller.validateStock('-1'), 'Quantité invalide');
    expect(controller.validateStock('2.5'), 'Quantité invalide');
    expect(controller.validateStock('0'), isNull);
  });

  test('rend le prix optionnel pour le vrac, obligatoire sinon', () {
    expect(controller.validatePrice(''), 'Prix requis');
    expect(controller.validatePrice('0'), 'Prix doit être positif');
    expect(controller.validatePrice('2.5'), isNull);

    controller.isBulkProduct.value = true;
    expect(controller.validatePrice(''), isNull);
    expect(controller.validatePrice('-1'), 'Prix invalide');
    expect(controller.validatePrice('3'), isNull);
  });

  test('gère les portions ajoutées et supprimées', () {
    controller.addPortion('25 cl', 0.25, 2);
    controller.addPortion('50 cl', 0.5, 3.5);

    expect(controller.portions, hasLength(2));
    expect(controller.portions.first.name, '25 cl');
    expect(controller.portions.last.price, 3.5);

    controller.removePortion(0);
    expect(controller.portions, hasLength(1));
    expect(controller.portions.single.name, '50 cl');
  });
}
