import CoreData

class CoreDataRevisionManager: ObservableObject {
    private let viewContext = PersistenceController.shared.container.viewContext
    
    @Published var subjects: [Subject] = []
    @Published var sessions: [RevisionSession] = []
    
    init() {
        fetchData()
    }
    
    func fetchData() {
        fetchSubjects()
        fetchSessions()
    }
    
    private func fetchSubjects() {
        let request: NSFetchRequest<SubjectEntity> = SubjectEntity.fetchRequest()
        do {
            let entities = try viewContext.fetch(request)
            subjects = entities.map { convertToSubject($0) }
        } catch {
            print("Fetch error: \(error)")
        }
    }
    
    // Conversion entre entités Core Data et structures Swift
    private func convertToSubject(_ entity: SubjectEntity) -> Subject {
        Subject(
            id: UUID(uuidString: entity.id!) ?? UUID(),
            name: entity.name ?? "",
            category: entity.category ?? "",
            difficulty: Int(entity.difficulty),
            estimatedDuration: Int(entity.estimatedDuration),
            createdDate: entity.createdDate ?? Date(),
            firstRevisionDate: entity.firstRevisionDate ?? Date(),
            isCompleted: entity.isCompleted,
            completionDate: entity.completionDate
        )
    }
    
    func save() {
        do {
            try viewContext.save()
        } catch {
            print("Save error: \(error)")
        }
    }
}