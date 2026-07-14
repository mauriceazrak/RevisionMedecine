// CloudKitManager.swift - Version complète et mise à jour

import SwiftUI
import CloudKit
import Foundation

// MARK: - DateFormatter Extension
extension DateFormatter {
    static let localizedDateTime: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateStyle = .short
        formatter.timeStyle = .short
        return formatter
    }()
}

// MARK: - ThrowingTaskGroup Extension
extension ThrowingTaskGroup {
    mutating func waitForAll() async throws {
        while let _ = try await next() {
            // Attendre que toutes les tâches se terminent
        }
    }
}

// MARK: - J-Method Preferences Structure
struct JMethodPreferences {
    let intervals: [Int]
    let lastModified: Date
    
    init(intervals: [Int]) {
        self.intervals = intervals
        self.lastModified = Date()
    }
    
    init(intervals: [Int], lastModified: Date) {
        self.intervals = intervals
        self.lastModified = lastModified
    }
}

// MARK: - CloudKit Manager
class CloudKitManager: ObservableObject {
    static let shared = CloudKitManager()
    
    @Published var isSignedInToiCloud = false
    @Published var syncStatus: SyncStatus = .idle
    @Published var lastSyncDate: Date?
    
    enum SyncStatus {
        case idle
        case syncing
        case success
        case error(String)
    }
    
    private let container = CKContainer(identifier: "iCloud.com.MauriceAZRAK.RevisionMedecine")
    private let database: CKDatabase
    
    // Record Types
    private let subjectRecordType = "Subject"
    private let sessionRecordType = "RevisionSession"
    private let categoryRecordType = "CustomCategory"
    private let preferencesRecordType = "JMethodPreferences"

    private init() {
        database = container.privateCloudDatabase
        checkiCloudAccountStatus()
    }
    
    // MARK: - iCloud Account Status
    func checkiCloudAccountStatus() {
        container.accountStatus { [weak self] status, error in
            DispatchQueue.main.async {
                switch status {
                case .available:
                    self?.isSignedInToiCloud = true
                case .noAccount:
                    self?.isSignedInToiCloud = false
                    self?.syncStatus = .error("Aucun compte iCloud connecté")
                case .restricted:
                    self?.isSignedInToiCloud = false
                    self?.syncStatus = .error("Compte iCloud restreint")
                case .couldNotDetermine:
                    self?.isSignedInToiCloud = false
                    self?.syncStatus = .error("Impossible de vérifier le statut iCloud")
                case .temporarilyUnavailable:
                    self?.isSignedInToiCloud = false
                    self?.syncStatus = .error("iCloud temporairement indisponible")
                @unknown default:
                    self?.isSignedInToiCloud = false
                    self?.syncStatus = .error("Statut iCloud inconnu")
                }
            }
        }
    }
    
    // MARK: - Complete Sync All Data
    func syncAllData(with revisionManager: RevisionManager) async {
        guard isSignedInToiCloud else {
            await MainActor.run {
                syncStatus = .error("Pas de connexion iCloud")
            }
            return
        }
        
        await MainActor.run {
            syncStatus = .syncing
        }
        
        do {
            print("🚀 Début de la synchronisation complète...")
            
            // 1. Vérifier et créer le schéma CloudKit si nécessaire
            try await ensureCompleteSchemaExists()
            
            // 2. Download de toutes les données cloud en parallèle
            print("📥 Téléchargement des données cloud...")
            async let cloudSubjectsTask = fetchSubjects()
            async let cloudSessionsTask = fetchSessions()
            async let cloudCategoriesTask = fetchCustomCategories()
            async let cloudJMethodTask = fetchJMethodPreferences()
            
            let (cloudSubjects, cloudSessions, cloudCategories, cloudJMethodPrefs) = try await (
                cloudSubjectsTask,
                cloudSessionsTask,
                cloudCategoriesTask,
                cloudJMethodTask
            )
            
            print("📊 Données récupérées du cloud :")
            print("   - \(cloudSubjects.count) subjects")
            print("   - \(cloudSessions.count) sessions")
            print("   - \(cloudCategories.count) catégories")
            print("   - Méthode J: \(cloudJMethodPrefs?.intervals ?? [])")
            
            // 3. Analyse complète des différences
            print("🔍 Analyse des différences...")
            let mergeResult = analyzeAllDifferences(
                localSubjects: revisionManager.subjects,
                localSessions: revisionManager.sessions,
                localCategories: revisionManager.customCategories,
                localJMethodIntervals: revisionManager.jMethodIntervals,
                cloudSubjects: cloudSubjects,
                cloudSessions: cloudSessions,
                cloudCategories: cloudCategories,
                cloudJMethodPrefs: cloudJMethodPrefs
            )
            
            print("🔄 Résultat de l'analyse :")
            print("   - \(mergeResult.subjectsToUpload.count) subjects à uploader")
            print("   - \(mergeResult.sessionsToUpload.count) sessions à uploader")
            print("   - \(mergeResult.categoriesToUpload.count) catégories à uploader")
            print("   - Méthode J à uploader: \(mergeResult.jMethodToUpload != nil ? "Oui" : "Non")")
            
            // 4. Upload en parallèle de tous les changements
            try await withThrowingTaskGroup(of: Void.self) { group in
                
                if !mergeResult.subjectsToUpload.isEmpty {
                    group.addTask {
                        print("📤 Upload de \(mergeResult.subjectsToUpload.count) subjects...")
                        try await self.upsertSubjects(mergeResult.subjectsToUpload)
                    }
                }
                
                if !mergeResult.sessionsToUpload.isEmpty {
                    group.addTask {
                        print("📤 Upload de \(mergeResult.sessionsToUpload.count) sessions...")
                        try await self.upsertSessions(mergeResult.sessionsToUpload)
                    }
                }
                
                if !mergeResult.categoriesToUpload.isEmpty {
                    group.addTask {
                        print("📤 Upload de \(mergeResult.categoriesToUpload.count) catégories...")
                        try await self.upsertCategories(mergeResult.categoriesToUpload)
                    }
                }
                
                if let jMethodToUpload = mergeResult.jMethodToUpload {
                    group.addTask {
                        print("📤 Upload de la configuration méthode J...")
                        try await self.upsertJMethodPreferences(jMethodToUpload)
                    }
                }
                
                try await group.waitForAll()
            }
            
            // 5. Application finale des résultats mergés
            await MainActor.run {
                print("🔄 Application des changements localement...")
                applyCompleteMergeResult(mergeResult, to: revisionManager)
                
                lastSyncDate = Date()
                syncStatus = .success
                
                print("✅ Synchronisation terminée avec succès!")
                print("📊 État final :")
                print("   - \(revisionManager.subjects.count) subjects")
                print("   - \(revisionManager.sessions.count) sessions")
                print("   - \(revisionManager.customCategories.count) catégories")
                print("   - Méthode J: \(revisionManager.jMethodIntervals)")
            }
            
        } catch {
            print("💥 Erreur de synchronisation: \(error.localizedDescription)")
            await MainActor.run {
                syncStatus = .error(error.localizedDescription)
            }
        }
    }

    // MARK: - Merge Analysis
    struct CompleteMergeResult {
        let subjectsToUpload: [Subject]
        let sessionsToUpload: [RevisionSession]
        let categoriesToUpload: [String]
        let jMethodToUpload: JMethodPreferences?
        
        let finalSubjects: [Subject]
        let finalSessions: [RevisionSession]
        let finalCategories: [String]
        let finalJMethodIntervals: [Int]
    }

    private func analyzeAllDifferences(
        localSubjects: [Subject],
        localSessions: [RevisionSession],
        localCategories: [String],
        localJMethodIntervals: [Int],
        cloudSubjects: [Subject],
        cloudSessions: [RevisionSession],
        cloudCategories: [String],
        cloudJMethodPrefs: JMethodPreferences?
    ) -> CompleteMergeResult {
        
        // ANALYSE DES SUBJECTS
        var finalSubjects: [Subject] = []
        var subjectsToUpload: [Subject] = []
        
        let allSubjectIds = Set(localSubjects.map { $0.id } + cloudSubjects.map { $0.id })
        
        for subjectId in allSubjectIds {
            let localSubject = localSubjects.first { $0.id == subjectId }
            let cloudSubject = cloudSubjects.first { $0.id == subjectId }
            
            switch (localSubject, cloudSubject) {
            case (let local?, let cloud?):
                if local.createdDate >= cloud.createdDate {
                    finalSubjects.append(local)
                    if local.createdDate > cloud.createdDate ||
                       local.isCompleted != cloud.isCompleted ||
                       local.name != cloud.name {
                        subjectsToUpload.append(local)
                    }
                } else {
                    finalSubjects.append(cloud)
                }
            case (let local?, nil):
                finalSubjects.append(local)
                subjectsToUpload.append(local)
            case (nil, let cloud?):
                finalSubjects.append(cloud)
            case (nil, nil):
                break
            }
        }
        
        // ANALYSE DES SESSIONS
        var finalSessions: [RevisionSession] = []
        var sessionsToUpload: [RevisionSession] = []
        
        let allSessionIds = Set(localSessions.map { $0.id } + cloudSessions.map { $0.id })
        
        for sessionId in allSessionIds {
            let localSession = localSessions.first { $0.id == sessionId }
            let cloudSession = cloudSessions.first { $0.id == sessionId }
            
            switch (localSession, cloudSession) {
            case (let local?, let cloud?):
                if local.completed || local.actualDuration != cloud.actualDuration || local.confidence != cloud.confidence {
                    finalSessions.append(local)
                    if local.completed != cloud.completed ||
                       local.actualDuration != cloud.actualDuration ||
                       local.confidence != cloud.confidence {
                        sessionsToUpload.append(local)
                    }
                } else {
                    finalSessions.append(cloud)
                }
            case (let local?, nil):
                finalSessions.append(local)
                sessionsToUpload.append(local)
            case (nil, let cloud?):
                finalSessions.append(cloud)
            case (nil, nil):
                break
            }
        }
        
        // ANALYSE DES CATÉGORIES
        let allCategories = Set(localCategories + cloudCategories)
        let finalCategories = Array(allCategories).sorted()
        let categoriesToUpload = localCategories.filter { !cloudCategories.contains($0) }
        
        // ANALYSE MÉTHODE J
        var finalJMethodIntervals = localJMethodIntervals
        var jMethodToUpload: JMethodPreferences? = nil
        
        if let cloudPrefs = cloudJMethodPrefs {
            let lastLocalModification = UserDefaults.standard.object(forKey: "jMethodLastModified") as? Date ?? Date.distantPast
            
            if Set(localJMethodIntervals) != Set(cloudPrefs.intervals) {
                if lastLocalModification > cloudPrefs.lastModified {
                    finalJMethodIntervals = localJMethodIntervals
                    jMethodToUpload = JMethodPreferences(intervals: localJMethodIntervals)
                    print("🔄 Version locale méthode J plus récente")
                } else {
                    finalJMethodIntervals = cloudPrefs.intervals
                    print("🔄 Version cloud méthode J plus récente")
                }
            }
        } else {
            jMethodToUpload = JMethodPreferences(intervals: localJMethodIntervals)
            print("🔄 Aucune méthode J dans le cloud, upload de la version locale")
        }
        
        return CompleteMergeResult(
            subjectsToUpload: subjectsToUpload,
            sessionsToUpload: sessionsToUpload,
            categoriesToUpload: categoriesToUpload,
            jMethodToUpload: jMethodToUpload,
            finalSubjects: finalSubjects,
            finalSessions: finalSessions,
            finalCategories: finalCategories,
            finalJMethodIntervals: finalJMethodIntervals
        )
    }

    // MARK: - Apply Complete Merge Result
    private func applyCompleteMergeResult(_ result: CompleteMergeResult, to revisionManager: RevisionManager) {
        revisionManager.subjects = result.finalSubjects
        revisionManager.sessions = result.finalSessions
        revisionManager.customCategories = result.finalCategories
        
        if result.finalJMethodIntervals != revisionManager.jMethodIntervals {
            revisionManager.jMethodIntervals = result.finalJMethodIntervals
            UserDefaults.standard.set(Date(), forKey: "jMethodLastModified")
            print("🔄 Configuration méthode J mise à jour: \(result.finalJMethodIntervals)")
        }
        
        revisionManager.saveData()
        
        print("📊 Merge appliqué avec succès:")
        print("   - \(result.finalSubjects.count) subjects")
        print("   - \(result.finalSessions.count) sessions")
        print("   - \(result.finalCategories.count) catégories")
        print("   - Méthode J: \(result.finalJMethodIntervals)")
    }

    // MARK: - Schema Management
    private func ensureCompleteSchemaExists() async throws {
        print("🔧 Vérification du schéma CloudKit complet...")
        
        let schemaExists = await checkIfSchemaExists()
        
        if !schemaExists {
            print("📝 Création du schéma CloudKit complet...")
            try await createCompleteInitialSchema()
            print("✅ Schéma CloudKit créé avec succès!")
        } else {
            print("✅ Schéma CloudKit prêt!")
        }
    }

    private func checkIfSchemaExists() async -> Bool {
        do {
            let subjectQuery = CKQuery(recordType: subjectRecordType, predicate: NSPredicate(value: true))
            _ = try await database.records(matching: subjectQuery)
            
            let sessionQuery = CKQuery(recordType: sessionRecordType, predicate: NSPredicate(value: true))
            _ = try await database.records(matching: sessionQuery)
            
            let categoryQuery = CKQuery(recordType: categoryRecordType, predicate: NSPredicate(value: true))
            _ = try await database.records(matching: categoryQuery)
            
            let preferencesQuery = CKQuery(recordType: preferencesRecordType, predicate: NSPredicate(value: true))
            _ = try await database.records(matching: preferencesQuery)
            
            return true
        } catch {
            return false
        }
    }

    private func createCompleteInitialSchema() async throws {
        let tempSubject = CKRecord(recordType: subjectRecordType, recordID: CKRecord.ID(recordName: "temp-schema-subject"))
        tempSubject["name"] = "Schema Init"
        tempSubject["category"] = "temp"
        tempSubject["difficulty"] = 1
        tempSubject["estimatedDuration"] = 1
        tempSubject["createdDate"] = Date()
        tempSubject["firstRevisionDate"] = Date()
        tempSubject["isCompleted"] = false
        
        let tempSession = CKRecord(recordType: sessionRecordType, recordID: CKRecord.ID(recordName: "temp-schema-session"))
        tempSession["subjectId"] = "temp"
        tempSession["scheduledDate"] = Date()
        tempSession["jDay"] = 1
        tempSession["completed"] = false
        tempSession["notes"] = "temp"
        
        let tempCategory = CKRecord(recordType: categoryRecordType, recordID: CKRecord.ID(recordName: "temp-schema-category"))
        tempCategory["name"] = "temp"
        
        let tempPreferences = CKRecord(recordType: preferencesRecordType, recordID: CKRecord.ID(recordName: "temp-schema-preferences"))
        tempPreferences["intervals"] = [1, 7, 30]
        tempPreferences["lastModified"] = Date()
        
        try await database.save(tempSubject)
        try await database.save(tempSession)
        try await database.save(tempCategory)
        try await database.save(tempPreferences)
        
        try await database.deleteRecord(withID: tempSubject.recordID)
        try await database.deleteRecord(withID: tempSession.recordID)
        try await database.deleteRecord(withID: tempCategory.recordID)
        try await database.deleteRecord(withID: tempPreferences.recordID)
    }

    // MARK: - Fetch Methods
    private func fetchSubjects() async throws -> [Subject] {
        let query = CKQuery(recordType: subjectRecordType, predicate: NSPredicate(value: true))
        let records = try await performQuery(query)
        let subjects = records.compactMap { createSubject(from: $0) }
        print("📥 Récupéré \(subjects.count) subjects du cloud")
        return subjects
    }

    private func fetchSessions() async throws -> [RevisionSession] {
        let query = CKQuery(recordType: sessionRecordType, predicate: NSPredicate(value: true))
        let records = try await performQuery(query)
        let sessions = records.compactMap { createSession(from: $0) }
        print("📥 Récupéré \(sessions.count) sessions du cloud")
        return sessions
    }

    private func fetchCustomCategories() async throws -> [String] {
        let query = CKQuery(recordType: categoryRecordType, predicate: NSPredicate(value: true))
        let records = try await performQuery(query)
        let categories = records.compactMap { $0["name"] as? String }
        print("📥 Récupéré \(categories.count) catégories du cloud")
        return categories
    }

    private func fetchJMethodPreferences() async throws -> JMethodPreferences? {
        let query = CKQuery(recordType: preferencesRecordType, predicate: NSPredicate(value: true))
        let records = try await performQuery(query)
        
        guard let record = records.first else {
            print("📥 Aucune configuration méthode J trouvée dans le cloud")
            return nil
        }
        
        guard let intervalsData = record["intervals"] as? [Int],
              let lastModified = record["lastModified"] as? Date else {
            print("❌ Erreur de format dans les préférences méthode J")
            return nil
        }
        
        print("📥 Récupéré configuration méthode J du cloud: \(intervalsData)")
        return JMethodPreferences(intervals: intervalsData, lastModified: lastModified)
    }

    // MARK: - Upsert Methods
    private func upsertSubjects(_ subjects: [Subject]) async throws {
        for subject in subjects {
            let record = createSubjectRecord(from: subject)
            do {
                _ = try await database.save(record)
                print("✅ Subject sauvé: \(subject.name)")
            } catch {
                print("❌ Erreur subject \(subject.name): \(error.localizedDescription)")
            }
        }
    }

    private func upsertSessions(_ sessions: [RevisionSession]) async throws {
        for session in sessions {
            let record = createSessionRecord(from: session)
            do {
                _ = try await database.save(record)
                print("✅ Session sauvée: \(session.id)")
            } catch {
                print("❌ Erreur session \(session.id): \(error.localizedDescription)")
            }
        }
    }

    private func upsertCategories(_ categories: [String]) async throws {
        for category in categories {
            let record = createCategoryRecord(from: category)
            do {
                _ = try await database.save(record)
                print("✅ Catégorie sauvée: \(category)")
            } catch {
                print("❌ Erreur catégorie \(category): \(error.localizedDescription)")
            }
        }
    }

    private func upsertJMethodPreferences(_ preferences: JMethodPreferences) async throws {
        let recordID = CKRecord.ID(recordName: "user-jmethod-preferences")
        let record = CKRecord(recordType: preferencesRecordType, recordID: recordID)
        
        record["intervals"] = preferences.intervals
        record["lastModified"] = preferences.lastModified
        
        do {
            _ = try await database.save(record)
            print("✅ Configuration méthode J sauvée dans le cloud")
        } catch {
            print("❌ Erreur sauvegarde méthode J: \(error.localizedDescription)")
            throw error
        }
    }

    // MARK: - Record Creation
    private func createSubjectRecord(from subject: Subject) -> CKRecord {
        let record = CKRecord(recordType: subjectRecordType, recordID: CKRecord.ID(recordName: subject.id.uuidString))
        record["name"] = subject.name
        record["category"] = subject.category
        record["difficulty"] = subject.difficulty
        record["estimatedDuration"] = subject.estimatedDuration
        record["createdDate"] = subject.createdDate
        record["firstRevisionDate"] = subject.firstRevisionDate
        record["isCompleted"] = subject.isCompleted
        record["completionDate"] = subject.completionDate
        return record
    }
    
    private func createSessionRecord(from session: RevisionSession) -> CKRecord {
        let record = CKRecord(recordType: sessionRecordType, recordID: CKRecord.ID(recordName: session.id.uuidString))
        record["subjectId"] = session.subjectId.uuidString
        record["scheduledDate"] = session.scheduledDate
        record["jDay"] = session.jDay
        record["completed"] = session.completed
        record["actualDuration"] = session.actualDuration
        record["confidence"] = session.confidence
        record["notes"] = session.notes
        return record
    }
    
    private func createCategoryRecord(from category: String) -> CKRecord {
        let record = CKRecord(recordType: categoryRecordType, recordID: CKRecord.ID(recordName: category))
        record["name"] = category
        return record
    }
    
    // MARK: - Object Creation from Records
    private func createSubject(from record: CKRecord) -> Subject? {
        guard let id = UUID(uuidString: record.recordID.recordName),
              let name = record["name"] as? String,
              let category = record["category"] as? String,
              let difficulty = record["difficulty"] as? Int,
              let estimatedDuration = record["estimatedDuration"] as? Int,
              let createdDate = record["createdDate"] as? Date,
              let firstRevisionDate = record["firstRevisionDate"] as? Date,
              let isCompleted = record["isCompleted"] as? Bool else {
            return nil
        }
        
        let completionDate = record["completionDate"] as? Date
        
        return Subject(
            id: id,
            name: name,
            category: category,
            difficulty: difficulty,
            estimatedDuration: estimatedDuration,
            createdDate: createdDate,
            firstRevisionDate: firstRevisionDate,
            isCompleted: isCompleted,
            completionDate: completionDate
        )
    }
    
    private func createSession(from record: CKRecord) -> RevisionSession? {
        guard let id = UUID(uuidString: record.recordID.recordName),
              let subjectIdString = record["subjectId"] as? String,
              let subjectId = UUID(uuidString: subjectIdString),
              let scheduledDate = record["scheduledDate"] as? Date,
              let jDay = record["jDay"] as? Int,
              let completed = record["completed"] as? Bool,
              let notes = record["notes"] as? String else {
            return nil
        }
        
        let actualDuration = record["actualDuration"] as? Int
        let confidence = record["confidence"] as? Int
        
        return RevisionSession(
            id: id,
            subjectId: subjectId,
            scheduledDate: scheduledDate,
            jDay: jDay,
            completed: completed,
            actualDuration: actualDuration,
            confidence: confidence,
            notes: notes
        )
    }
    
    // MARK: - Helper Methods
    private func performQuery(_ query: CKQuery) async throws -> [CKRecord] {
        let (matchResults, _) = try await database.records(matching: query)
        var records: [CKRecord] = []
        
        for (_, result) in matchResults {
            switch result {
            case .success(let record):
                records.append(record)
            case .failure(let error):
                print("Erreur lors de la récupération d'un record: \(error)")
            }
        }
        
        return records
    }
}

// MARK: - RevisionManager Extension
extension RevisionManager {
    @MainActor
    func performCloudSync() {
        Task {
            await CloudKitManager.shared.syncAllData(with: self)
        }
    }
}

// MARK: - CloudKit Settings View
struct CloudKitSettingsView: View {
    @EnvironmentObject var revisionManager: RevisionManager
    @StateObject private var cloudManager = CloudKitManager.shared
    @Environment(\.dismiss) private var dismiss
    
    private var isSyncing: Bool {
        if case .syncing = cloudManager.syncStatus {
            return true
        }
        return false
    }
    
    private var errorMessage: String? {
        if case .error(let message) = cloudManager.syncStatus {
            return message
        }
        return nil
    }
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: ModernDesign.Spacing.lg) {
                    VStack(spacing: ModernDesign.Spacing.sm) {
                        ZStack {
                            Circle()
                                .fill(LinearGradient(colors: [ModernDesign.Colors.primary.opacity(0.2), ModernDesign.Colors.primary.opacity(0.1)], startPoint: .topLeading, endPoint: .bottomTrailing))
                                .frame(width: 80, height: 80)
                            
                            Image(systemName: "icloud.fill")
                                .font(.system(size: 40))
                                .foregroundColor(ModernDesign.Colors.primary)
                        }
                        
                        Text(L("settings.icloud"))
                            .font(.system(size: 24, weight: .bold, design: .rounded))
                        
                        Text(L("settings.icloud.subtitle"))
                            .font(.system(size: 16, weight: .medium))
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .padding(.top, ModernDesign.Spacing.lg)
                    
                    ModernCard {
                        VStack(alignment: .leading, spacing: ModernDesign.Spacing.md) {
                            HStack {
                                Image(systemName: cloudManager.isSignedInToiCloud ? "checkmark.circle.fill" : "xmark.circle.fill")
                                    .foregroundColor(cloudManager.isSignedInToiCloud ? ModernDesign.Colors.success : ModernDesign.Colors.danger)
                                Text(L("icloud.status"))
                                    .font(.system(size: 16, weight: .semibold))
                                Spacer()
                            }
                            
                            Text(cloudManager.isSignedInToiCloud ? L("icloud.connected") : L("icloud.not_connected"))

                                .foregroundColor(cloudManager.isSignedInToiCloud ? ModernDesign.Colors.success : ModernDesign.Colors.danger)
                            
                            if let lastSync = cloudManager.lastSyncDate {
                                Text(String(format: L("icloud.last_sync"), DateFormatter.localizedDateTime.string(from: lastSync)))
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                        }
                    }
                    .padding(.horizontal, ModernDesign.Spacing.lg)
                    
                    if isSyncing {
                        ModernCard {
                            HStack {
                                ProgressView()
                                    .scaleEffect(0.8)
                                Text(L("icloud.syncing"))
                                    .font(.system(size: 16, weight: .medium))
                                Spacer()
                            }
                        }
                        .padding(.horizontal, ModernDesign.Spacing.lg)
                    }
                    
                    if let message = errorMessage {
                        ModernCard {
                            HStack {
                                Image(systemName: "exclamationmark.triangle.fill")
                                    .foregroundColor(ModernDesign.Colors.danger)
                                VStack(alignment: .leading) {
                                    Text(L("icloud.sync_error"))
                                        .font(.system(size: 16, weight: .semibold))
                                        .foregroundColor(ModernDesign.Colors.danger)
                                    Text(message)
                                        .font(.system(size: 14))
                                        .foregroundColor(.secondary)
                                }
                                Spacer()
                            }
                        }
                        .padding(.horizontal, ModernDesign.Spacing.lg)
                    }
                    
                    VStack(spacing: ModernDesign.Spacing.md) {
                        if cloudManager.isSignedInToiCloud {
                            GradientButton(L("icloud.sync_now"), icon: "arrow.clockwise") {
                                revisionManager.performCloudSync()
                            }
                            .disabled(isSyncing)
                        } else {
                            Button(L("icloud.open_settings")) {
                                if let url = URL(string: UIApplication.openSettingsURLString) {
                                    UIApplication.shared.open(url)
                                }
                            }
                            .foregroundColor(ModernDesign.Colors.primary)
                            .font(.system(size: 16, weight: .semibold))
                        }
                    }
                    .padding(.horizontal, ModernDesign.Spacing.lg)
                    
                    ModernCard {
                        VStack(alignment: .leading, spacing: ModernDesign.Spacing.sm) {
                            HStack {
                                Image(systemName: "info.circle.fill")
                                    .foregroundColor(ModernDesign.Colors.primary)
                                Text(L("icloud.about"))
                                    .font(.system(size: 16, weight: .semibold))
                                Spacer()
                            }
                            
                            Text(L("icloud.features"))

                                .font(.system(size: 14))
                                .foregroundColor(.secondary)
                        }
                    }
                    .padding(.horizontal, ModernDesign.Spacing.lg)
                }
            }
            .navigationTitle(L("settings.icloud"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(L("alert.close")) { dismiss() }
                        .fontWeight(.semibold)
                }
            }
        }
        .onAppear {
            cloudManager.checkiCloudAccountStatus()
        }
    }
}
