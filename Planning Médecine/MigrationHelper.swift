//
//  MigrationHelper.swift
//  Planning Médecine
//
//  Migration UserDefaults vers Core Data avec votre modèle existant
//

import Foundation
import CoreData

class MigrationHelper {
    static let shared = MigrationHelper()
    private let context = PersistenceController.shared.container.viewContext
    
    private let userDefaults = UserDefaults.standard
    private let subjectsKey = "SavedSubjects"
    private let sessionsKey = "SavedSessions"
    private let categoriesKey = "SavedCategories"
    private let jMethodKey = "JMethodIntervals"
    private let migrationCompletedKey = "CoreDataMigrationCompleted"
    
    func migrateDataIfNeeded() {
        guard !userDefaults.bool(forKey: migrationCompletedKey) else {
            print("Migration already completed")
            return
        }
        
        print("Starting migration from UserDefaults to Core Data...")
        
        // Migrer les paramètres d'abord
        migrateSettings()
        
        // Migrer les sujets
        migrateSubjects()
        
        // Migrer les sessions
        migrateSessions()
        
        // Sauvegarder le contexte
        do {
            try context.save()
            print("Migration completed successfully")
            
            userDefaults.set(true, forKey: migrationCompletedKey)
            userDefaults.synchronize()
            
        } catch {
            print("Migration failed: \(error)")
        }
    }
    
    private func migrateSettings() {
        // Vérifier s'il existe déjà des paramètres
        let request: NSFetchRequest<Settings> = Settings.fetchRequest()
        let existingSettings = try? context.fetch(request)
        
        if existingSettings?.isEmpty == false {
            print("Settings already exist, skipping migration")
            return
        }
        
        print("Creating settings entity...")
        
        let settings = Settings(context: context)
        
        // Migrer les catégories personnalisées
        if let categories = userDefaults.array(forKey: categoriesKey) as? [String] {
            settings.customCategories = categories.joined(separator: ",")
            print("Migrating \(categories.count) custom categories")
        } else {
            settings.customCategories = ""
        }
        
        // Migrer les intervalles J-Method
        if let intervals = userDefaults.array(forKey: jMethodKey) as? [Int] {
            settings.jMethodIntervals = intervals.map { String($0) }.joined(separator: ",")
            print("Migrating J-Method intervals: \(intervals)")
        } else {
            settings.jMethodIntervals = "1,7,30,90,365"
        }
        
        print("Settings migrated successfully")
    }
    
    private func migrateSubjects() {
        guard let subjectsData = userDefaults.data(forKey: subjectsKey) else {
            print("No subjects data to migrate")
            return
        }
        
        do {
            let subjects = try JSONDecoder().decode([Subject].self, from: subjectsData)
            print("Migrating \(subjects.count) subjects...")
            
            for subject in subjects {
                let entity = SubjectEntity(context: context)
                entity.id = subject.id.uuidString
                entity.name = subject.name
                entity.category = subject.category
                entity.difficulty = Int16(subject.difficulty)
                entity.estimatedDuration = Int16(subject.estimatedDuration)
                entity.createdDate = subject.createdDate
                entity.firstRevisionDate = subject.firstRevisionDate
                entity.isCompleted = subject.isCompleted
                entity.completionDate = subject.completionDate
            }
            
            print("Subjects migrated successfully")
            
        } catch {
            print("Error migrating subjects: \(error)")
        }
    }
    
    private func migrateSessions() {
        guard let sessionsData = userDefaults.data(forKey: sessionsKey) else {
            print("No sessions data to migrate")
            return
        }
        
        do {
            let sessions = try JSONDecoder().decode([RevisionSession].self, from: sessionsData)
            print("Migrating \(sessions.count) sessions...")
            
            for session in sessions {
                let entity = RevisionSessionEntity(context: context)
                entity.id = session.id.uuidString
                entity.subjectId = session.subjectId.uuidString
                entity.scheduledDate = session.scheduledDate
                entity.jDay = Int16(session.jDay)
                entity.completed = session.completed
                entity.actualDuration = Int16(session.actualDuration ?? 0)
                entity.confidence = Int16(session.confidence ?? 0)
                entity.notes = session.notes
            }
            
            print("Sessions migrated successfully")
            
        } catch {
            print("Error migrating sessions: \(error)")
        }
    }
    
    func cleanupOldData() {
        guard userDefaults.bool(forKey: migrationCompletedKey) else {
            print("Migration not completed, skipping cleanup")
            return
        }
        
        print("Cleaning up old UserDefaults data...")
        
        userDefaults.removeObject(forKey: subjectsKey)
        userDefaults.removeObject(forKey: sessionsKey)
        userDefaults.removeObject(forKey: categoriesKey)
        userDefaults.removeObject(forKey: jMethodKey)
        userDefaults.synchronize()
        
        print("Cleanup completed")
    }
    
    // Méthode pour forcer la remigration (utile pour le debug)
    func resetMigrationFlag() {
        userDefaults.removeObject(forKey: migrationCompletedKey)
        userDefaults.synchronize()
        print("Migration flag reset")
    }
}