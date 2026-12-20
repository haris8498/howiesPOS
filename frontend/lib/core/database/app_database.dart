import 'package:drift/drift.dart';
import 'encrypted_connection.dart';

// Tables
import 'tables/local_orders_tables.dart';
import 'tables/sync_outbox_table.dart';
import 'tables/terminal_sequences_table.dart';
import 'tables/offline_print_jobs_table.dart';
import 'tables/sync_cursors_table.dart';
import 'tables/sync_conflicts_table.dart';
import 'tables/local_daily_calculations_table.dart';
import 'tables/catalog_tables.dart';

// DAOs
import 'daos/orders_dao.dart';
import 'daos/outbox_dao.dart';
import 'daos/catalog_dao.dart';
import 'daos/sync_cursors_dao.dart';
import 'daos/daily_calculations_dao.dart';
import 'daos/terminal_sequences_dao.dart';
import 'daos/print_jobs_dao.dart';
import 'daos/retention_dao.dart';

part 'app_database.g.dart';

/// Central Drift Database for Hungry Howie's POS.
///
/// Encrypted using SQLCipher AES-256 with Windows DPAPI derived key.
/// Configured with Spec §5.1 SQLite pragmas (WAL mode, synchronous NORMAL,
/// busy_timeout 5000ms, foreign_keys ON).
@DriftDatabase(
  tables: [
    LocalOrders,
    LocalOrderItems,
    LocalOrderPayments,
    SyncOutbox,
    TerminalSequences,
    OfflinePrintJobs,
    SyncCursors,
    SyncConflicts,
    LocalDailyCalculations,
    LocalMenuCategories,
    LocalMenuItems,
    LocalMenuItemSizes,
    LocalMenuItemOptions,
    LocalDeals,
    LocalDealComponents,
    LocalRestaurantTables,
    LocalFloorZones,
    LocalStaffUsers,
    LocalRolePermissions,
    LocalStoreSettings,
  ],
  daos: [
    OrdersDao,
    OutboxDao,
    CatalogDao,
    SyncCursorsDao,
    DailyCalculationsDao,
    TerminalSequencesDao,
    PrintJobsDao,
    RetentionDao,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? e]) : super(e ?? openEncryptedConnection());

  @override
  int get schemaVersion => 5;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (Migrator m) async {
          await m.createAll();
        },
        onUpgrade: (Migrator m, int from, int to) async {
          if (from < 2) {
            await _migrateTo2(m);
          }
          if (from < 3) {
            await _migrateTo3(m);
          }
          if (from < 4) {
            await _migrateTo4(m);
          }
          if (from < 5) {
            await _migrateTo5(m);
          }
        },
        beforeOpen: (OpeningDetails details) async {
          // Guarantee foreign key constraints are enforced
          await customStatement('PRAGMA foreign_keys = ON;');
          // SYNC-021: Composite indexes on sync_outbox for high performance queue drainage
          await customStatement(
            'CREATE INDEX IF NOT EXISTS idx_sync_outbox_queue ON sync_outbox (status, dependency_order, created_at);',
          );
          await customStatement(
            'CREATE INDEX IF NOT EXISTS idx_sync_outbox_entity ON sync_outbox (entity_type, entity_id);',
          );
        },
      );

  /// Version 2: SYNC-012/TBL-12: Add is_deleted to local_restaurant_tables
  Future<void> _migrateTo2(Migrator m) async {
    await m.addColumn(localRestaurantTables, localRestaurantTables.isDeleted);
  }

  /// Version 3: D-05 (SYNC-032): Order line-item ledger columns
  Future<void> _migrateTo3(Migrator m) async {
    await m.addColumn(localOrderItems, localOrderItems.voidedAt);
    await m.addColumn(localOrderItems, localOrderItems.voidedBy);
    await m.addColumn(localOrderItems, localOrderItems.supersedesItemId);
    await m.addColumn(localOrderItems, localOrderItems.createdByDeviceId);
    await m.addColumn(localOrderItems, localOrderItems.clientCreatedAt);
  }

  /// Version 4: OBX-12 (#21): Add schema_version to sync_outbox
  Future<void> _migrateTo4(Migrator m) async {
    await m.addColumn(syncOutbox, syncOutbox.schemaVersion);
  }

  /// Version 5: Persist menu image paths and descriptions locally for offline mode
  Future<void> _migrateTo5(Migrator m) async {
    Future<void> safeAddColumn(TableInfo table, GeneratedColumn column) async {
      try {
        await m.addColumn(table, column);
      } catch (e) {
        if (!e.toString().toLowerCase().contains('duplicate column')) rethrow;
      }
    }

    await safeAddColumn(localMenuCategories, localMenuCategories.imagePath);
    await safeAddColumn(localMenuCategories, localMenuCategories.description);
    await safeAddColumn(localMenuItems, localMenuItems.imageUrl);
    await safeAddColumn(localMenuItems, localMenuItems.description);
    await safeAddColumn(localDeals, localDeals.imagePath);
    await safeAddColumn(localDeals, localDeals.description);
  }

  /// Convenience retention pruning method (30-day synced) per Directive Q9.2.
  Future<RetentionPruneResult> pruneSyncedDataOlderThan({
    Duration olderThan = const Duration(days: 30),
    DateTime? referenceDate,
  }) {
    return retentionDao.pruneSyncedDataOlderThan(
      olderThan: olderThan,
      referenceDate: referenceDate,
    );
  }
}
