import 'package:airbar_backend_client/airbar_backend_client.dart';

enum ProductStockLevel { untracked, out, low, good }

double availableProductStock(Product product) {
  final capacity = product.bulkTotalQuantity;
  if (product.isBulkProduct && capacity != null) {
    return product.stockQuantity * capacity +
        (product.currentUnitRemaining ?? 0);
  }
  return product.stockQuantity.toDouble();
}

double productStockAlertThreshold(Product product) {
  final capacity = product.bulkTotalQuantity;
  if (product.isBulkProduct && capacity != null) {
    return product.minStockAlert * capacity;
  }
  return product.minStockAlert.toDouble();
}

ProductStockLevel productStockLevel(Product product) {
  if (!product.trackStock) return ProductStockLevel.untracked;
  final available = availableProductStock(product);
  if (available <= 0) return ProductStockLevel.out;
  if (available <= productStockAlertThreshold(product)) {
    return ProductStockLevel.low;
  }
  return ProductStockLevel.good;
}
