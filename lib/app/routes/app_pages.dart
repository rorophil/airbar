import 'package:get/get.dart';
import 'app_routes.dart';
import 'middlewares/auth_middleware.dart';
import 'middlewares/admin_middleware.dart';
import '../modules/splash/bindings/splash_binding.dart';
import '../modules/splash/views/splash_view.dart';
import '../modules/login/bindings/login_binding.dart';
import '../modules/login/views/login_view.dart';
import '../modules/settings/bindings/settings_binding.dart';
import '../modules/settings/views/server_config_view.dart';
import '../modules/user/shop/bindings/shop_binding.dart';
import '../modules/user/shop/views/shop_view.dart';
import '../modules/user/cart/bindings/cart_binding.dart';
import '../modules/user/cart/views/cart_view.dart';
import '../modules/user/checkout/bindings/checkout_binding.dart';
import '../modules/user/checkout/views/checkout_view.dart';
import '../modules/admin/dashboard/bindings/dashboard_binding.dart';
import '../modules/admin/dashboard/views/dashboard_view.dart';
import '../modules/admin/batch_billing/batch_billing_view.dart';
import '../modules/admin/batch_billing/batch_billing_controller.dart';
import '../modules/admin/users/bindings/users_binding.dart';
import '../modules/admin/users/views/users_view.dart';
import '../modules/admin/users/bindings/user_form_binding.dart';
import '../modules/admin/users/views/user_form_view.dart';
import '../modules/admin/users/bindings/user_credit_binding.dart';
import '../modules/admin/users/views/user_credit_view.dart';
import '../modules/admin/users/bindings/user_cart_binding.dart';
import '../modules/admin/users/views/user_cart_view.dart';
import '../modules/admin/products/bindings/products_binding.dart';
import '../modules/admin/products/views/products_view.dart';
import '../modules/admin/products/bindings/product_form_binding.dart';
import '../modules/admin/products/views/product_form_view.dart';
import '../modules/admin/categories/bindings/categories_binding.dart';
import '../modules/admin/categories/views/categories_view.dart';
import '../modules/admin/categories/bindings/category_form_binding.dart';
import '../modules/admin/categories/views/category_form_view.dart';
import '../modules/admin/stock/bindings/stock_binding.dart';
import '../modules/admin/stock/views/stock_view.dart';
import '../modules/admin/stock/bindings/restock_binding.dart';
import '../modules/admin/stock/views/restock_view.dart';
import '../modules/admin/transactions/bindings/transactions_binding.dart';
import '../modules/admin/transactions/views/transactions_view.dart';
import '../modules/admin/export/bindings/export_binding.dart';
import '../modules/admin/export/views/export_view.dart';
import '../modules/cashier/bindings/cashier_binding.dart';
import '../modules/cashier/views/cashier_view.dart';
import '../modules/cashier/views/cashier_checkout_view.dart';
import '../modules/cashier/views/cashier_receipt_view.dart';

/// Configuration des pages et bindings de l'application
///
/// Définit la liste complète des routes GetX avec leurs vues
/// et bindings associés (injection de dépendances).
///
/// Chaque [GetPage] associe:
/// - Une route ([AppRoutes])
/// - Une vue (Widget)
/// - Un binding (pour l'injection de dépendances GetX)
class AppPages {
  /// Liste de toutes les pages de l'application
  ///
  /// Utilisée dans GetMaterialApp.getPages
  static final routes = [
    // === Splash ===
    // Page de démarrage avec logo et chargement initial
    GetPage(
      name: AppRoutes.SPLASH,
      page: () => const SplashView(),
      binding: SplashBinding(),
    ),

    // === Login ===
    // Authentification par code PIN (4 chiffres)
    GetPage(
      name: AppRoutes.LOGIN,
      page: () => const LoginView(),
      binding: LoginBinding(),
    ),

    // === Server Config ===
    // Configuration de l'IP et du port du serveur Serverpod
    GetPage(
      name: AppRoutes.SERVER_CONFIG,
      page: () => const ServerConfigView(),
      binding: SettingsBinding(),
    ),

    // === User Routes ===
    // Section utilisateur (boutique, panier, checkout)

    // Boutique: affichage des produits par catégorie
    GetPage(
      name: AppRoutes.USER_SHOP,
      page: () => const ShopView(),
      binding: ShopBinding(),
      middlewares: [AuthMiddleware()],
    ),
    // Panier: liste des articles sélectionnés avec quantités
    GetPage(
      name: AppRoutes.USER_CART,
      page: () => const CartView(),
      binding: CartBinding(),
      middlewares: [AuthMiddleware()],
    ),
    // Checkout: validation PIN et confirmation d'achat
    GetPage(
      name: AppRoutes.USER_CHECKOUT,
      page: () => const CheckoutView(),
      binding: CheckoutBinding(),
      middlewares: [AuthMiddleware()],
    ),

    // === Cashier Routes ===
    // Module de caisse pour ventes aux non-membres (accessible par tous les membres)

    // Mode Caisse: interface de vente avec panier temps réel
    GetPage(
      name: AppRoutes.CASHIER,
      page: () => const CashierView(),
      binding: CashierBinding(),
      middlewares: [AuthMiddleware()],
    ),
    // Validation vente caisse: choix paiement (espèces/carte) et PIN vendeur
    GetPage(
      name: AppRoutes.CASHIER_CHECKOUT,
      page: () => const CashierCheckoutView(),
      binding: CashierBinding(),
      middlewares: [AuthMiddleware()],
    ),
    // Reçu de vente: affichage et options impression/partage PDF
    GetPage(
      name: AppRoutes.CASHIER_RECEIPT,
      page: () => const CashierReceiptView(),
      binding: CashierBinding(),
      middlewares: [AuthMiddleware()],
    ),

    // === Admin Routes ===
    // Section administration (gestion utilisateurs, produits, stock, etc.)

    // Dashboard: page d'accueil admin avec statistiques
    GetPage(
      name: AppRoutes.ADMIN_DASHBOARD,
      page: () => const DashboardView(),
      binding: DashboardBinding(),
      middlewares: [AdminMiddleware()],
    ),
    GetPage(
      name: AppRoutes.ADMIN_BATCH_BILLING,
      page: () => const BatchBillingView(),
      binding: BindingsBuilder(() {
        Get.lazyPut<BatchBillingController>(() => BatchBillingController());
      }),
      middlewares: [AdminMiddleware()],
    ),
    // Gestion des utilisateurs: liste
    GetPage(
      name: AppRoutes.ADMIN_USERS,
      page: () => const UsersView(),
      binding: UsersBinding(),
      middlewares: [AdminMiddleware()],
    ),
    // Gestion des utilisateurs: formulaire création/édition
    GetPage(
      name: AppRoutes.ADMIN_USER_FORM,
      page: () => const UserFormView(),
      binding: UserFormBinding(),
      middlewares: [AdminMiddleware()],
    ),
    // Gestion des utilisateurs: crédit/débit de compte
    GetPage(
      name: AppRoutes.ADMIN_USER_CREDIT,
      page: () => const UserCreditView(),
      binding: UserCreditBinding(),
      middlewares: [AdminMiddleware()],
    ),
    // Gestion des utilisateurs: consultation/vidage/forçage du panier
    GetPage(
      name: AppRoutes.ADMIN_USER_CART,
      page: () => const UserCartView(),
      binding: UserCartBinding(),
      middlewares: [AdminMiddleware()],
    ),
    // Gestion des produits: liste
    GetPage(
      name: AppRoutes.ADMIN_PRODUCTS,
      page: () => const ProductsView(),
      binding: ProductsBinding(),
      middlewares: [AdminMiddleware()],
    ),
    // Gestion des produits: formulaire création/édition
    GetPage(
      name: AppRoutes.ADMIN_PRODUCT_FORM,
      page: () => const ProductFormView(),
      binding: ProductFormBinding(),
      middlewares: [AdminMiddleware()],
    ),
    // Gestion des catégories: liste
    GetPage(
      name: AppRoutes.ADMIN_CATEGORIES,
      page: () => const CategoriesView(),
      binding: CategoriesBinding(),
      middlewares: [AdminMiddleware()],
    ),
    // Gestion des catégories: formulaire création/édition
    GetPage(
      name: AppRoutes.ADMIN_CATEGORY_FORM,
      page: () => const CategoryFormView(),
      binding: CategoryFormBinding(),
      middlewares: [AdminMiddleware()],
    ),
    // Gestion du stock: vue d'ensemble et alertes
    GetPage(
      name: AppRoutes.ADMIN_STOCK,
      page: () => const StockView(),
      binding: StockBinding(),
      middlewares: [AdminMiddleware()],
    ),
    // Gestion du stock: réapprovisionnement d'un produit
    GetPage(
      name: AppRoutes.ADMIN_STOCK_RESTOCK,
      page: () => const RestockView(),
      binding: RestockBinding(),
      middlewares: [AdminMiddleware()],
    ),
    // Historique complet des transactions
    GetPage(
      name: AppRoutes.ADMIN_TRANSACTIONS,
      page: () => const TransactionsView(),
      binding: TransactionsBinding(),
      middlewares: [AdminMiddleware()],
    ),
    // Export de données (produits, transactions) en CSV
    GetPage(
      name: AppRoutes.ADMIN_EXPORT,
      page: () => const ExportView(),
      binding: ExportBinding(),
      middlewares: [AdminMiddleware()],
    ),
  ];
}
