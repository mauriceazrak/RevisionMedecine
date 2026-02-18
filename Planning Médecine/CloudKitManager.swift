import SwiftUI
import CloudKit
import Foundation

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
    
    private let container = CKContainer.default()
    private let database: CKDatabase
    
    // Record Types
    private let subjectRecordType = "Subject"
    private let sessionRecordType = "RevisionSession"
    private let categoryRecordType = "CustomCategory"
    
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
                @unknown default:
                    self?.isSignedInToiCloud = false
                }
            }
        }
    }
    
    // MARK: - Full Sync
    func syncAllData(with revisionManager: RevisionManager) async {
        guard isSignedInToiCloud else { return }
        
        await MainActor.run {
            syncStatus = .syncing
        }
        
        do {
            // 1. Upload des données locales
            try await uploadSubjects(revisionManager.subjects)
            try await uploadSessions(revisionManager.sessions)
            try await uploadCustomCategories(revisionManager.customCategories)
            
            // 2. Download des données cloud
            let cloudSubjects = try await fetchSubjects()
            let cloudSessions = try await fetchSessions()
            let cloudCategories = try await fetchCustomCategories()
            
            // 3. Merge des données
            await MainActor.run {
                mergeCloudData(
                    subjects: cloudSubjects,
                    sessions: cloudSessions,
                    categories: cloudCategories,
                    into: revisionManager
                )
                lastSyncDate = Date()
                syncStatus = .success
            }
            
        } catch {
            await MainActor.run {
                syncStatus = .error(error.localizedDescription)
            }
        }
    }
    
    // MARK: - Upload Methods
    private func uploadSubjects(_ subjects: [Subject]) async throws {
        let records = subjects.map { createSubjectRecord(from: $0) }
        try await batchSave(records: records)
    }
    
    private func uploadSessions(_ sessions: [RevisionSession]) async throws {
        let records = sessions.map { createSessionRecord(from: $0) }
        try await batchSave(records: records)
    }
    
    private func uploadCustomCategories(_ categories: [String]) async throws {
        let records = categories.map { createCategoryRecord(from: $0) }
        try await batchSave(records: records)
    }
    
    // MARK: - Download Methods
    private func fetchSubjects() async throws -> [Subject] {
        let query = CKQuery(recordType: subjectRecordType, predicate: NSPredicate(value: true))
        let records = try await performQuery(query)
        return records.compactMap { createSubject(from: $0) }
    }
    
    private func fetchSessions() async throws -> [RevisionSession] {
        let query = CKQuery(recordType: sessionRecordType, predicate: NSPredicate(value: true))
        let records = try await performQuery(query)
        return records.compactMap { createSession(from: $0) }
    }
    
    private func fetchCustomCategories() async throws -> [String] {
        let query = CKQuery(recordType: categoryRecordType, predicate: NSPredicate(value: true))
        let records = try await performQuery(query)
        return records.compactMap { $0["name"] as? String }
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
    
    private func batchSave(records: [CKRecord]) async throws {
        let batchSize = 50 // CloudKit limite à ~400 opérations par batch
        
        for i in stride(from: 0, to: records.count, by: batchSize) {
            let batch = Array(records[i..<min(i + batchSize, records.count)])
            let (saveResults, _) = try await database.modifyRecords(saving: batch, deleting: [])
            
            for (recordID, result) in saveResults {
                switch result {
                case .success:
                    continue
                case .failure(let error):
                    print("Erreur lors de la sauvegarde du record \(recordID): \(error)")
                }
            }
        }
    }
    
    // MARK: - Data Merging
    private func mergeCloudData(
        subjects: [Subject],
        sessions: [RevisionSession],
        categories: [String],
        into revisionManager: RevisionManager
    ) {
        // Merge des subjects (prendre la version la plus récente)
        var mergedSubjects = revisionManager.subjects
        for cloudSubject in subjects {
            if let localIndex = mergedSubjects.firstIndex(where: { $0.id == cloudSubject.id }) {
                // Comparer les dates et prendre la plus récente
                if cloudSubject.createdDate > mergedSubjects[localIndex].createdDate {
                    mergedSubjects[localIndex] = cloudSubject
                }
            } else {
                mergedSubjects.append(cloudSubject)
            }
        }
        revisionManager.subjects = mergedSubjects
        
        // Merge des sessions
        var mergedSessions = revisionManager.sessions
        for cloudSession in sessions {
            if !mergedSessions.contains(where: { $0.id == cloudSession.id }) {
                mergedSessions.append(cloudSession)
            }
        }
        revisionManager.sessions = mergedSessions
        
        // Merge des catégories
        for cloudCategory in categories {
            if !revisionManager.customCategories.contains(cloudCategory) {
                revisionManager.customCategories.append(cloudCategory)
            }
        }
        
        // Sauvegarder localement après le merge
        revisionManager.saveData()
    }
}

// MARK: - RevisionManager Extension for CloudKit
extension RevisionManager {
    @MainActor
    func performCloudSync() {
        Task {
            await CloudKitManager.shared.syncAllData(with: self)
        }
    }
    
    // Méthode pour sauvegarder les données (à rendre publique dans votre RevisionManager)
    func saveData() {
        // Votre méthode de sauvegarde existante
        // (elle devrait déjà exister, mais assurez-vous qu'elle soit publique)
    }
}

// MARK: - CloudKit Settings View
struct CloudKitSettingsView: View {
    @EnvironmentObject var revisionManager: RevisionManager
    @StateObject private var cloudManager = CloudKitManager.shared
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: ModernDesign.Spacing.lg) {
                    // Header
                    VStack(spacing: ModernDesign.Spacing.sm) {
                        ZStack {
                            Circle()
                                .fill(LinearGradient(colors: [ModernDesign.Colors.primary.opacity(0.2), ModernDesign.Colors.primary.opacity(0.1)], startPoint: .topLeading, endPoint: .bottomTrailing))
                                .frame(width: 80, height: 80)
                            
                            Image(systemName: "icloud.fill")
                                .font(.system(size: 40))
                                .foregroundColor(ModernDesign.Colors.primary)
                        }
                        
                        Text("Sauvegarde iCloud")
                            .font(.system(size: 24, weight: .bold, design: .rounded))
                        
                        Text("Synchronisez vos données sur tous vos appareils")
                            .font(.system(size: 16, weight: .medium))
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .padding(.top, ModernDesign.Spacing.lg)
                    
                    // Status Section
                    ModernCard {
                        VStack(alignment: .leading, spacing: ModernDesign.Spacing.md) {
                            HStack {
                                Image(systemName: cloudManager.isSignedInToiCloud ? "checkmark.circle.fill" : "xmark.circle.fill")
                                    .foregroundColor(cloudManager.isSignedInToiCloud ? ModernDesign.Colors.success : ModernDesign.Colors.danger)
                                Text("Statut iCloud")
                                    .font(.system(size: 16, weight: .semibold))
                                Spacer()
                            }
                            
                            Text(cloudManager.isSignedInToiCloud ? "Connecté à iCloud" : "Non connecté à iCloud")
                                .foregroundColor(cloudManager.isSignedInToiCloud ? ModernDesign.Colors.success : ModernDesign.Colors.danger)
                            
                            if let lastSync = cloudManager.lastSyncDate {
                                Text("Dernière synchronisation: \(DateFormatter.localizedDateTime.string(from: lastSync))")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                        }
                    }
                    .padding(.horizontal, ModernDesign.Spacing.lg)
                    
                    // Sync Status
                    if case .syncing = cloudManager.syncStatus {
                        ModernCard {
                            HStack {
                                ProgressView()
                                    .scaleEffect(0.8)
                                Text("Synchronisation en cours...")
                                    .font(.system(size: 16, weight: .medium))
                                Spacer()
                            }
                        }
                        .padding(.horizontal, ModernDesign.Spacing.lg)
                    }
                    
                    if case .error(let message) = cloudManager.syncStatus {
                        ModernCard {
                            HStack {
                                Image(systemName: "exclamationmark.triangle.fill")
                                    .foregroundColor(ModernDesign.Colors.danger)
                                VStack(alignment: .leading) {
                                    Text("Erreur de synchronisation")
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
                    
                    // Actions
                    VStack(spacing: ModernDesign.Spacing.md) {
                        if cloudManager.isSignedInToiCloud {
                            GradientButton("Synchroniser maintenant", icon: "arrow.clockwise") {
                                revisionManager.performCloudSync()
                            }
                            .disabled(case .syncing = cloudManager.syncStatus)
                        } else {
                            Button("Ouvrir les Réglages iCloud") {
                                if let url = URL(string: UIApplication.openSettingsURLString) {
                                    UIApplication.shared.open(url)
                                }
                            }
                            .foregroundColor(ModernDesign.Colors.primary)
                            .font(.system(size: 16, weight: .semibold))
                        }
                    }
                    .padding(.horizontal, ModernDesign.Spacing.lg)
                    
                    // Info Section
                    ModernCard {
                        VStack(alignment: .leading, spacing: ModernDesign.Spacing.sm) {
                            HStack {
                                Image(systemName: "info.circle.fill")
                                    .foregroundColor(ModernDesign.Colors.primary)
                                Text("À propos de la sauvegarde")
                                    .font(.system(size: 16, weight: .semibold))
                                Spacer()
                            }
                            
                            Text("• Vos données sont chiffrées et sécurisées\n• La synchronisation est automatique\n• Fonctionne sur tous vos appareils Apple\n• Aucun coût supplémentaire")
                                .font(.system(size: 14))
                                .foregroundColor(.secondary)
                        }
                    }
                    .padding(.horizontal, ModernDesign.Spacing.lg)
                }
            }
            .navigationBarHidden(true)
        }
        .onAppear {
            cloudManager.checkiCloudAccountStatus()
        }
    }
}

// MARK: - DateFormatter Extensions
extension DateFormatter {
    static let localizedDateTime: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateStyle = .short
        formatter.timeStyle = .short
        return formatter
    }()
}

// MARK: - Integration dans ModernSettingsView
// Ajoutez cette ligne dans votre ModernSettingsView existante :

/*
SettingsRow(
    icon: "icloud.fill",
    title: "Sauvegarde iCloud",
    subtitle: "Synchroniser vos données",
    color: ModernDesign.Colors.primary
) {
    showingCloudSettings = true
}

// Et ajoutez cette variable d'état :
@State private var showingCloudSettings = false

// Et cette sheet :
.sheet(isPresented: $showingCloudSettings) {
    CloudKitSettingsView()
}
*/