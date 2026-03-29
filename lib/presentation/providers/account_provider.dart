import 'dart:async';
import 'package:flutter/material.dart';
import '../../domain/models/account.dart';
import '../../domain/repositories/account_repository.dart';
import '../../service_locator.dart';

class AccountProvider extends ChangeNotifier {
  final AccountRepository _repository = ServiceLocator.accountRepository;
  
  List<Account> _all = [];
  List<Account> get all => _all;
  
  double get totalBalance => _all.fold(0.0, (sum, a) => sum + a.balance);

  AccountProvider() {
    _init();
  }

  Future<void> _init() async {
    _all = await _repository.getAll();
    notifyListeners();
    
    // Listen for changes
    _repository.watchAll().listen((accounts) {
      _all = accounts;
      notifyListeners();
    });
  }

  Future<void> save(Account a) async {
    await _repository.save(a);
  }

  Future<void> update(Account a) async {
    await _repository.update(a);
  }

  Future<void> delete(String uuid) async {
    await _repository.delete(uuid);
  }

  Future<void> deleteAccountWithChoice({required String uuid, required bool deleteTransactions}) async {
    await ServiceLocator.transactionRepository.clearAccountData(uuid, deleteTransactions: deleteTransactions);
    await _repository.delete(uuid);
  }
}
