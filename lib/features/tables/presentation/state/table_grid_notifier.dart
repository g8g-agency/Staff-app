// lib/features/tables/presentation/state/table_grid_notifier.dart
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import '../../domain/entities/restaurant_table.dart';
import '../../providers/tables_providers.dart';
import 'table_grid_state.dart';

part 'table_grid_notifier.g.dart';

@Riverpod(keepAlive: true)
class TableGridNotifier extends _$TableGridNotifier {
  StreamSubscription<List<RestaurantTable>>? _subscription;
  bool _disposed = false;

  @override
  FutureOr<TableGridState> build() async {
    _disposed = false;
    final useCase = ref.watch(watchTablesUseCaseProvider);

    // Register cleanup synchronously before any async gap
    ref.onDispose(() {
      _disposed = true;
      _subscription?.cancel();
      _subscription = null;
    });

    // Subscribe to domain stream of table changes
    _subscription = useCase().listen(
      (tables) {
        if (!_disposed) {
          state = AsyncData(TableGridState(tables: tables, isLoading: false));
        }
      },
      onError: (err, stack) {
        if (!_disposed) {
          state = AsyncError(err, stack);
        }
      },
    );

    // Fetch tables (repository falls back to local cache on network/timeout failure)
    try {
      final initialTables = await ref.read(tablesRepositoryProvider).getTables();
      return TableGridState(tables: initialTables, isLoading: false);
    } catch (_) {
      return const TableGridState(tables: [], isLoading: false);
    }
  }

  Future<void> refreshTables() async {
    if (_disposed) return;
    try {
      final freshTables = await ref.read(tablesRepositoryProvider).getTables();
      if (!_disposed) {
        state = AsyncData(TableGridState(tables: freshTables, isLoading: false));
      }
    } catch (e) {
      debugPrint('[TableGridNotifier] refreshTables failed: $e');
    }
  }

  Future<void> updateStatus(String tableId, TableStatus status) async {
    final updateUseCase = ref.read(updateTableStatusUseCaseProvider);
    final previousState = state.value;
    
    state = AsyncData(TableGridState(
      tables: previousState?.tables ?? [],
      isLoading: true,
    ));

    try {
      await updateUseCase(tableId, status);
    } catch (e) {
      state = AsyncData(TableGridState(
        tables: previousState?.tables ?? [],
        errorMessage: e.toString(),
      ));
    }
  }

  Future<void> mergeTables(List<String> sourceTableIds, String targetTableId) async {
    final previousState = state.value;
    state = AsyncData(TableGridState(
      tables: previousState?.tables ?? [],
      isLoading: true,
    ));

    try {
      await ref.read(tablesRepositoryProvider).mergeTables(sourceTableIds, targetTableId);
    } catch (e) {
      state = AsyncData(TableGridState(
        tables: previousState?.tables ?? [],
        errorMessage: e.toString(),
      ));
    }
  }


}
