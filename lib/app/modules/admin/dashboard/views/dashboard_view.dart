import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:airbar/app/core/utils/trace_logger.dart';
import '../controllers/dashboard_controller.dart';
import '../../../../core/values/app_colors.dart';
import '../../../../core/values/app_strings.dart';

/// Vue du module Dashboard Admin
///
/// Tableau de bord principal pour les administrateurs.
/// Affiche une grille de cards cliquables pour accéder aux différents modules.
///
/// Composants principaux:
/// - AppBar: Titre + Bouton déconnexion
/// - Message bienvenue: "Bienvenue, [Nom Admin]"
/// - Grille de modules: 2 colonnes avec cards icône + titre
/// - Card Boutique: Accès rapide à la boutique utilisateur
///
/// Modules accessibles:
/// - Utilisateurs: Gestion membres + crédits/débits
/// - Produits: Catalogue + prix + activation/désactivation
/// - Catégories: Organisation du catalogue
/// - Stock: Réapprovisionnement + historique mouvements
/// - Transactions: Historique + remboursements
/// - Export: Génération rapports CSV/Excel
///
/// Interactions:
/// - Tap card → Navigation vers le module correspondant
/// - Tap déconnexion → Confirmation puis retour login
///
/// Responsive: Adaptation automatique avec FlutterScreenUtil.
class DashboardView extends GetView<DashboardController> {
  DashboardView({Key? key}) : super(key: key) {
    Trace.create('DashboardView');
  }

  @override
  Widget build(BuildContext context) {
    Trace.call('DashboardView', 'build');
    return Scaffold(
      appBar: AppBar(
        title: const Text(AppStrings.admin),
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.textWhite,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: controller.logout,
            tooltip: AppStrings.logout,
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(24.w),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Message de bienvenue avec nom de l'admin
              Text(
                'Bienvenue,',
                style: TextStyle(
                  fontSize: 16.sp,
                  color: AppColors.textSecondary,
                ),
              ),
              SizedBox(height: 4.h),
              Text(
                controller.adminName,
                style: TextStyle(
                  fontSize: 28.sp,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),

              SizedBox(height: 32.h),

              // Management sections grid
              GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: 2,
                mainAxisSpacing: 8.h,
                crossAxisSpacing: 8.w,
                childAspectRatio: 1.6,
                children: [
                  _DashboardCard(
                    icon: Icons.shopping_bag,
                    title: 'Boutique',
                    subtitle: 'Acheter des produits',
                    color: AppColors.accent,
                    onTap: controller.goToShop,
                  ),
                  _DashboardCard(
                    icon: Icons.point_of_sale,
                    title: 'Caisse',
                    subtitle: 'Vendre aux non-membres',
                    color: AppColors.success,
                    onTap: () => Get.toNamed('/cashier'),
                  ),
                  _DashboardCard(
                    icon: Icons.people,
                    title: AppStrings.users,
                    subtitle: 'Gérer les utilisateurs',
                    color: AppColors.primaryLight,
                    onTap: controller.goToUsers,
                  ),
                  _DashboardCard(
                    icon: Icons.group_add,
                    title: 'Facturation par lot',
                    subtitle: 'Facturer plusieurs membres',
                    color: AppColors.primaryDark,
                    onTap: controller.goToBatchBilling,
                  ),
                  _DashboardCard(
                    icon: Icons.inventory_2,
                    title: AppStrings.products,
                    subtitle: 'Gérer les produits',
                    color: AppColors.accentLight,
                    onTap: controller.goToProducts,
                  ),
                  _DashboardCard(
                    icon: Icons.category,
                    title: AppStrings.categories,
                    subtitle: 'Gérer les catégories',
                    color: AppColors.success,
                    onTap: controller.goToCategories,
                  ),
                  _DashboardCard(
                    icon: Icons.warehouse,
                    title: AppStrings.stock,
                    subtitle: 'Gérer les stocks',
                    color: AppColors.warning,
                    onTap: controller.goToStock,
                  ),
                  _DashboardCard(
                    icon: Icons.receipt_long,
                    title: AppStrings.transactions,
                    subtitle: 'Voir les transactions',
                    color: AppColors.info,
                    onTap: controller.goToTransactions,
                  ),
                  _DashboardCard(
                    icon: Icons.file_download,
                    title: AppStrings.export,
                    subtitle: 'Exporter les données',
                    color: AppColors.primary,
                    onTap: controller.goToExport,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DashboardCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;

  _DashboardCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.onTap,
  }) {
    Trace.create('_DashboardCard');
  }

  @override
  Widget build(BuildContext context) {
    Trace.call('_DashboardCard', 'build');
    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8.r)),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8.r),
        child: Container(
          padding: EdgeInsets.all(8.w),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8.r),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [color.withOpacity(0.8), color],
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 28.sp, color: AppColors.textWhite),
              SizedBox(height: 6.h),
              Text(
                title,
                style: TextStyle(
                  fontSize: 14.sp,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textWhite,
                ),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 2.h),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: 14.sp,
                  color: AppColors.textWhite.withOpacity(0.9),
                ),
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
