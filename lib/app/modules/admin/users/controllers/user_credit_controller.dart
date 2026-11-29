import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:airbar_backend_client/airbar_backend_client.dart';
import 'package:airbar/app/core/utils/trace_logger.dart';
import '../../../../data/repositories/user_repository.dart';
import '../../../../services/auth_service.dart';
import 'users_controller.dart';

/// Controller d'ajustement de solde utilisateur (Admin)
///
/// Permet aux administrateurs de créditer ou débiter le compte d'un membre.
/// Support des montants positifs (crédit) et négatifs (débit).
///
/// Fonctionnalités principales:
/// - Crédit de compte: montant positif (ex: +50€)
/// - Débit de compte: montant négatif (ex: -20€)
/// - Notes optionnelles pour justifier l'opération (ex: "Remboursement", "Pénalité")
/// - Validation: montant != 0 requis
/// - Rechargement automatique de la liste utilisateurs
///
/// Workflow:
/// 1. Récupération de l'utilisateur depuis arguments de navigation
/// 2. Saisie du montant (+ ou -) et notes optionnelles
/// 3. Validation et appel repository.creditAccount()
/// 4. Création automatique d'une transaction (type: credit)
/// 5. Rafraîchissement du compte connecté s'il a été ajusté
/// 6. Rechargement de UsersController et affichage du résultat
///
/// Note: L'endpoint backend vérifie que le solde final ne soit pas négatif.
class UserCreditController extends GetxController {
  final UserRepository _userRepository = Get.find();
  final AuthService _authService = Get.find();

  final amountController = TextEditingController();
  final notesController = TextEditingController();

  final isLoading = false.obs;

  User? user;

  UserCreditController() {
    Trace.create('UserCreditController');
  }

  @override
  void onInit() {
    Trace.call('UserCreditController', 'onInit');
    super.onInit();

    final args = Get.arguments;
    if (args != null) {
      user = args['user'];
    }
  }

  @override
  void onClose() {
    Trace.dispose('UserCreditController');
    amountController.dispose();
    notesController.dispose();
    super.onClose();
  }

  /// Credit or debit user account
  Future<void> creditAccount() async {
    Trace.call('UserCreditController', 'creditAccount');
    if (user == null) return;

    final amount = double.tryParse(amountController.text);
    if (amount == null || amount == 0) {
      Get.snackbar(
        'Erreur',
        'Veuillez entrer un montant valide (positif pour créditer, négatif pour débiter)',
        snackPosition: SnackPosition.BOTTOM,
      );
      return;
    }

    try {
      isLoading.value = true;

      await _userRepository.creditAccount(
        userId: user!.id!,
        amount: amount,
        notes: notesController.text.trim().isEmpty
            ? null
            : notesController.text.trim(),
      );

      final currentUser = _authService.currentUser.value;
      final isCurrentUser = currentUser != null && currentUser.id == user!.id;
      var refreshFailed = false;
      if (isCurrentUser) {
        try {
          final refreshedUser = await _userRepository.getUserById(user!.id!);
          if (refreshedUser == null) {
            refreshFailed = true;
          } else if (_authService.currentUser.value?.id == currentUser.id) {
            _authService.setUser(refreshedUser);
          }
        } catch (e) {
          debugPrint('Erreur de rafraîchissement du solde: $e');
          refreshFailed = true;
        }
      }

      // Reload users list
      try {
        Get.find<UsersController>().loadUsers();
      } catch (e) {
        // UsersController might not be in memory, ignore
      }

      // Return to previous screen
      Get.back(result: true);

      // Show success message
      final operation = amount > 0 ? 'crédité de' : 'débité de';
      Get.snackbar(
        'Succès',
        'Compte $operation ${amount.abs().toStringAsFixed(2)} €'
            '${refreshFailed ? '. Nouveau solde indisponible : ouvrez le panier pour le rafraîchir.' : ''}',
        backgroundColor: Colors.green,
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
      );
    } catch (e) {
      Get.snackbar(
        'Erreur',
        'Impossible de modifier le compte: $e',
        backgroundColor: Colors.red,
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
      );
    } finally {
      isLoading.value = false;
    }
  }
}
