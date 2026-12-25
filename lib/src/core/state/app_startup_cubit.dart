import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';

import 'package:thunder/src/core/persistence/database/database_utils.dart';

part 'app_startup_state.dart';

typedef StartupTaskRunner = Future<void> Function();

class AppStartupCubit extends Cubit<AppStartupState> {
  AppStartupCubit({required StartupTaskRunner taskRunner, StartupTaskRunner? databaseReset}) : _taskRunner = taskRunner, _databaseReset = databaseReset, super(const AppStartupState());

  final StartupTaskRunner _taskRunner;
  final StartupTaskRunner? _databaseReset;

  /// Runs the startup tasks. If [resetDatabase] is true, the database is reset beforehand.
  Future<void> initialize({bool resetDatabase = false}) async {
    if (state.status == AppStartupStatus.running) return;

    emit(const AppStartupState(status: AppStartupStatus.running));

    try {
      if (resetDatabase) await _databaseReset?.call();
      await _taskRunner();
      emit(const AppStartupState(status: AppStartupStatus.ready));
    } catch (error) {
      emit(AppStartupState(status: AppStartupStatus.failure, error: error.toString(), databaseDamaged: isDatabaseDamaged(error)));
    }
  }
}
