// lib/services/migration_service.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:developer';

class MigrationService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Migrate all existing citizens to citizenProgress collection
  Future<Map<String, dynamic>> migrateAllExistingCitizens() async {
    try {
      log('🔄 Starting migration...');

      // Get all citizens
      QuerySnapshot citizens = await _firestore.collection('citizens').get();

      int total = citizens.docs.length;
      int created = 0;
      int skipped = 0;
      int failed = 0;
      List<String> failedEmails = [];

      for (var doc in citizens.docs) {
        try {
          String email = doc.id;
          Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
          String fullName = data['fullName'] ?? 'User';

          // Check if progress already exists
          DocumentSnapshot progressDoc =
              await _firestore.collection('citizenProgress').doc(email).get();

          if (!progressDoc.exists) {
            // Create new progress document
            await _firestore.collection('citizenProgress').doc(email).set({
              'email': email,
              'fullName': fullName,
              'ecoPoints': 0,
              'weeklyPoints': {'week1': 0, 'week2': 0, 'week3': 0, 'week4': 0},
              'pointsBreakdown': {
                'complaints': 0,
                'cleanupActions': 0,
                'shareAwareness': 0,
                'reduceFootprint': 0,
              },
              'achievements': {
                'ecoAdcocate': false,
                'waterSaver': false,
                'greenEnergy': false,
                'wasteWarrior': false,
                'dailyStreak': true,
                'communityHero': false,
              },
              'createdAt': FieldValue.serverTimestamp(),
              'lastUpdated': FieldValue.serverTimestamp(),
            });

            created++;
            log('✅ Created: $email ($created/$total)');
          } else {
            skipped++;
            log('⏭️  Skipped: $email (already exists)');
          }
        } catch (e) {
          failed++;
          failedEmails.add(doc.id);
          log('❌ Failed: ${doc.id} - Error: $e');
        }
      }

      log('\n' + '=' * 50);
      log('✅ MIGRATION COMPLETE!');
      log('=' * 50);
      log('📊 Total citizens: $total');
      log('✅ Successfully created: $created');
      log('⏭️  Skipped (already exists): $skipped');
      log('❌ Failed: $failed');

      if (failedEmails.isNotEmpty) {
        log('\n⚠️  Failed emails:');
        for (var email in failedEmails) {
          log('   - $email');
        }
      }
      log('=' * 50 + '\n');

      return {
        'success': true,
        'total': total,
        'created': created,
        'skipped': skipped,
        'failed': failed,
        'failedEmails': failedEmails,
      };
    } catch (e) {
      log('❌ Migration failed: $e');
      return {'success': false, 'error': e.toString()};
    }
  }

  /// Check migration status
  Future<Map<String, dynamic>> checkMigrationStatus() async {
    try {
      QuerySnapshot citizens = await _firestore.collection('citizens').get();
      QuerySnapshot progress =
          await _firestore.collection('citizenProgress').get();

      int totalCitizens = citizens.docs.length;
      int totalProgress = progress.docs.length;
      int remaining = totalCitizens - totalProgress;

      return {
        'totalCitizens': totalCitizens,
        'totalProgress': totalProgress,
        'remaining': remaining,
        'percentage':
            totalCitizens > 0
                ? ((totalProgress / totalCitizens) * 100).toStringAsFixed(1)
                : '0',
      };
    } catch (e) {
      log('Error checking migration status: $e');
      return {};
    }
  }

  /// Migrate single user (useful for testing)
  Future<bool> migrateSingleUser(String email) async {
    try {
      // Check if already exists
      DocumentSnapshot progressDoc =
          await _firestore.collection('citizenProgress').doc(email).get();

      if (progressDoc.exists) {
        log('⚠️  Progress already exists for $email');
        return true;
      }

      // Get citizen data
      DocumentSnapshot citizenDoc =
          await _firestore.collection('citizens').doc(email).get();

      if (!citizenDoc.exists) {
        log('❌ Citizen not found: $email');
        return false;
      }

      Map<String, dynamic> data = citizenDoc.data() as Map<String, dynamic>;
      String fullName = data['fullName'] ?? 'User';

      // Create progress document
      await _firestore.collection('citizenProgress').doc(email).set({
        'email': email,
        'fullName': fullName,
        'ecoPoints': 0,
        'weeklyPoints': {'week1': 0, 'week2': 0, 'week3': 0, 'week4': 0},
        'pointsBreakdown': {
          'complaints': 0,
          'cleanupActions': 0,
          'shareAwareness': 0,
          'reduceFootprint': 0,
        },
        'achievements': {
          'ecoAdcocate': false,
          'waterSaver': false,
          'greenEnergy': false,
          'wasteWarrior': false,
          'dailyStreak': true,
          'communityHero': false,
        },
        'createdAt': FieldValue.serverTimestamp(),
        'lastUpdated': FieldValue.serverTimestamp(),
      });

      log('✅ Successfully migrated: $email');
      return true;
    } catch (e) {
      log('❌ Error migrating user: $e');
      return false;
    }
  }

  /// Delete all progress documents (use with caution!)
  Future<Map<String, dynamic>> deleteAllProgress() async {
    try {
      log('🗑️  Deleting all progress documents...');

      QuerySnapshot progressDocs =
          await _firestore.collection('citizenProgress').get();

      int total = progressDocs.docs.length;
      int deleted = 0;

      WriteBatch batch = _firestore.batch();
      int batchCount = 0;

      for (var doc in progressDocs.docs) {
        batch.delete(doc.reference);
        batchCount++;

        // Firestore batch limit is 500
        if (batchCount >= 500) {
          await batch.commit();
          batch = _firestore.batch();
          batchCount = 0;
        }

        deleted++;
        log('🗑️  Deleted: ${doc.id} ($deleted/$total)');
      }

      // Commit remaining operations
      if (batchCount > 0) {
        await batch.commit();
      }

      log('✅ All progress documents deleted!');

      return {'success': true, 'deleted': deleted};
    } catch (e) {
      log('❌ Error deleting progress: $e');
      return {'success': false, 'error': e.toString()};
    }
  }
}
