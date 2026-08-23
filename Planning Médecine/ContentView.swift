import SwiftUI
import Foundation
import GoogleMobileAds
import AVFoundation

// MARK: - Design System
struct ModernDesign {
    // Colors
    struct Colors {
        static let primary = Color(red: 0.2, green: 0.6, blue: 1.0)
        static let secondary = Color(red: 0.5, green: 0.5, blue: 0.5)
        static let accent = Color(red: 1.0, green: 0.4, blue: 0.6)
        static let success = Color(red: 0.2, green: 0.8, blue: 0.4)
        static let warning = Color(red: 1.0, green: 0.6, blue: 0.2)
        static let danger = Color(red: 1.0, green: 0.3, blue: 0.3)
        
        static let cardBackground = Color(.systemBackground)
        static let surfaceBackground = Color(.secondarySystemBackground)
    }
    
    // Spacing
    struct Spacing {
        static let xs: CGFloat = 4
        static let sm: CGFloat = 8
        static let md: CGFloat = 16
        static let lg: CGFloat = 24
        static let xl: CGFloat = 32
    }
    
    // Corner Radius
    struct CornerRadius {
        static let sm: CGFloat = 12
        static let md: CGFloat = 16
        static let lg: CGFloat = 20
        static let xl: CGFloat = 28
    }
    
    // Shadows
    static func cardShadow() -> some View {
        Rectangle()
            .fill(.clear)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: CornerRadius.md))
            .shadow(color: .black.opacity(0.1), radius: 8, x: 0, y: 4)
    }
}

// MARK: - Custom Views
struct ModernCard<Content: View>: View {
    let content: Content
    let padding: CGFloat
    
    init(padding: CGFloat = ModernDesign.Spacing.md, @ViewBuilder content: () -> Content) {
        self.content = content()
        self.padding = padding
    }
    
    var body: some View {
        content
            .padding(padding)
            .background(ModernDesign.Colors.cardBackground)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: ModernDesign.CornerRadius.md))
            .overlay(
                RoundedRectangle(cornerRadius: ModernDesign.CornerRadius.md)
                    .stroke(Color.primary.opacity(0.1), lineWidth: 1)
            )
            .shadow(color: .black.opacity(0.05), radius: 8, x: 0, y: 4)
    }
}


struct GradientButton: View {
    let title: String
    let icon: String?
    let gradient: LinearGradient
    let action: () -> Void
    
    init(_ title: String, icon: String? = nil, gradient: LinearGradient = LinearGradient(colors: [ModernDesign.Colors.primary, ModernDesign.Colors.accent], startPoint: .leading, endPoint: .trailing), action: @escaping () -> Void) {
        self.title = title
        self.icon = icon
        self.gradient = gradient
        self.action = action
    }
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: ModernDesign.Spacing.sm) {
                if let icon = icon {
                    Image(systemName: icon)
                        .font(.system(size: 16, weight: .semibold))
                }
                Text(title)
                    .font(.system(size: 16, weight: .semibold))
            }
            .foregroundColor(.white)
            .padding(.horizontal, ModernDesign.Spacing.md)
            .padding(.vertical, ModernDesign.Spacing.sm)
            .background(gradient, in: RoundedRectangle(cornerRadius: ModernDesign.CornerRadius.sm))
            .shadow(color: ModernDesign.Colors.primary.opacity(0.3), radius: 8, x: 0, y: 4)
        }
        .scaleEffect(1.0)
        .animation(.easeInOut(duration: 0.1), value: false)
    }
}

struct AnimatedTabView: View {
    @Binding var selectedTab: Int
    let tabs: [(String, String, Int)]
    
    var body: some View {
        HStack(spacing: 0) {
            ForEach(tabs, id: \.2) { tab in
                Button(action: {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                        selectedTab = tab.2
                    }
                }) {
                    VStack(spacing: ModernDesign.Spacing.xs) {
                        Image(systemName: tab.0)
                            .font(.system(size: 20, weight: selectedTab == tab.2 ? .semibold : .regular))
                            .foregroundColor(selectedTab == tab.2 ? ModernDesign.Colors.primary : .secondary)
                            .scaleEffect(selectedTab == tab.2 ? 1.1 : 1.0)
                        
                        Text(tab.1)
                            .font(.system(size: 10, weight: selectedTab == tab.2 ? .semibold : .regular))
                            .foregroundColor(selectedTab == tab.2 ? ModernDesign.Colors.primary : .secondary)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, ModernDesign.Spacing.sm)
                }
                .buttonStyle(PlainButtonStyle())
            }
        }
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: ModernDesign.CornerRadius.lg))
        .overlay(
            RoundedRectangle(cornerRadius: ModernDesign.CornerRadius.lg)
                .stroke(.quaternary, lineWidth: 0.5)
        )
        .padding(.horizontal, ModernDesign.Spacing.md)
        .padding(.bottom, ModernDesign.Spacing.sm)
    }
}

// MARK: - Models
struct Subject: Identifiable, Codable {
    let id: UUID
    var name: String
    var category: String
    var difficulty: Int
    var estimatedDuration: Int
    var createdDate: Date
    var firstRevisionDate: Date
    var isCompleted: Bool
    var completionDate: Date?
    
    init(id: UUID = UUID(), name: String, category: String, difficulty: Int, estimatedDuration: Int, createdDate: Date, firstRevisionDate: Date, isCompleted: Bool, completionDate: Date? = nil) {
        self.id = id
        self.name = name
        self.category = category
        self.difficulty = difficulty
        self.estimatedDuration = estimatedDuration
        self.createdDate = createdDate
        self.firstRevisionDate = firstRevisionDate
        self.isCompleted = isCompleted
        self.completionDate = completionDate
    }
}

struct RevisionSession: Identifiable, Codable {
    var id = UUID()
    var subjectId: UUID
    var scheduledDate: Date
    var jDay: Int
    var completed: Bool
    var actualDuration: Int?
    var confidence: Int?
    var notes: String
}

struct JMethodScheduler {
    static func generateRevisionSessions(for subject: Subject, startDate: Date, intervals: [Int]) -> [RevisionSession] {
        var sessions: [RevisionSession] = []
        
        for interval in intervals {
            let scheduledDate = Calendar.current.date(byAdding: .day, value: interval, to: startDate) ?? startDate
            
            let session = RevisionSession(
                subjectId: subject.id,
                scheduledDate: scheduledDate,
                jDay: interval,
                completed: false,
                notes: ""
            )
            sessions.append(session)
        }
        
        return sessions
    }
}


// MARK: - Data Manager
class RevisionManager: ObservableObject {
    @Published var subjects: [Subject] = []
    @Published var sessions: [RevisionSession] = []
    @Published var customCategories: [String] = []
    @Published var jMethodIntervals: [Int] = [1, 7, 30, 90, 365]
    
    private let userDefaults = UserDefaults.standard
    private let subjectsKey = "SavedSubjects"
    private let sessionsKey = "SavedSessions"
    private let categoriesKey = "SavedCategories"
    private let jMethodKey = "JMethodIntervals"
    
    var defaultCategories: [String] {
        return CategoryManager.defaultCategoryKeys
    }
    
    init() {
        loadData()
        migrateExistingCategories()
    }
    
    // MARK: - Category Management with CategoryManager System
    func getAllCategoriesWithDisplayNames() -> [(key: String, displayName: String)] {
        let allKeys = defaultCategories + customCategories
        return allKeys.map { key in
            (key: key, displayName: CategoryManager.displayName(for: key))
        }
    }
    
    func getAllCategories() -> [String] {
        return getAllCategoriesWithDisplayNames().map { $0.displayName }
    }
    
    func getAllCategoryKeys() -> [String] {
        return defaultCategories + customCategories
    }
    
    func migrateExistingCategories() {
        var needsSave = false
        
        for i in subjects.indices {
            let newKey = CategoryManager.keyForDisplayName(subjects[i].category)
            if newKey != subjects[i].category {
                subjects[i].category = newKey
                needsSave = true
            }
        }
        
        var newCustomCategories: [String] = []
        for category in customCategories {
            let newKey = CategoryManager.keyForDisplayName(category)
            if !CategoryManager.defaultCategoryKeys.contains(newKey) &&
               newKey != CategoryManager.otherCategoryKey &&
               !newCustomCategories.contains(newKey) {
                newCustomCategories.append(newKey)
            }
        }
        
        if newCustomCategories != customCategories {
            customCategories = newCustomCategories
            needsSave = true
        }
        
        if needsSave {
            saveData()
        }
    }
    
    func addCategory(_ categoryDisplayName: String) {
        let trimmed = categoryDisplayName.trimmingCharacters(in: .whitespaces)
        if !trimmed.isEmpty {
            let categoryKey = trimmed
            
            let isDefaultCategory = CategoryManager.defaultCategoryKeys.contains { key in
                CategoryManager.displayName(for: key) == trimmed
            }
            
            if !isDefaultCategory && !customCategories.contains(categoryKey) && !getAllCategoryKeys().contains(categoryKey) {
                customCategories.append(categoryKey)
                saveData()
            }
        }
    }
    
    func updateCategory(from oldName: String, to newName: String) {
        let oldKey = CategoryManager.keyForDisplayName(oldName)
        
        if CategoryManager.defaultCategoryKeys.contains(oldKey) {
            return
        }
        
        if let index = customCategories.firstIndex(of: oldKey) {
            customCategories[index] = newName.trimmingCharacters(in: .whitespaces)
        }
        
        for i in subjects.indices {
            if subjects[i].category == oldKey {
                subjects[i].category = newName.trimmingCharacters(in: .whitespaces)
            }
        }
        
        saveData()
    }
    
    func deleteCategory(_ categoryKey: String) {
        if !defaultCategories.contains(categoryKey) {
            customCategories.removeAll { $0 == categoryKey }
            
            for i in subjects.indices {
                if subjects[i].category == categoryKey {
                    subjects[i].category = CategoryManager.otherCategoryKey
                }
            }
            
            saveData()
        }
    }
    
    // MARK: - Session Management
    func getDaysOverdue(for session: RevisionSession) -> Int {
        let today = Calendar.current.startOfDay(for: Date())
        let sessionDate = Calendar.current.startOfDay(for: session.scheduledDate)
        
        if sessionDate < today {
            return Calendar.current.dateComponents([.day], from: sessionDate, to: today).day ?? 0
        }
        return 0
    }
    
    func getOverdueSessions() -> [RevisionSession] {
        let today = Calendar.current.startOfDay(for: Date())
        return sessions.filter { session in
            let sessionDate = Calendar.current.startOfDay(for: session.scheduledDate)
            return sessionDate < today && !session.completed
        }
    }

    /// Reprogramme toutes les révisions en retard à aujourd'hui, en un geste.
    /// Solde le retard (badge de l'app et notifications) sans rien perdre.
    func rescheduleOverdueToToday() {
        let today = Calendar.current.startOfDay(for: Date())
        var changed = false
        for index in sessions.indices {
            let sessionDate = Calendar.current.startOfDay(for: sessions[index].scheduledDate)
            if sessionDate < today && !sessions[index].completed {
                sessions[index].scheduledDate = today
                changed = true
            }
        }
        if changed {
            saveData()
            updateAllNotifications()
        }
    }
    
    func getPendingRevisionsCount() -> Int {
        return getTodaysSessions().count
    }
    
    func getTodaysSessions() -> [RevisionSession] {
        let today = Calendar.current.startOfDay(for: Date())
        return sessions.filter { session in
            let sessionDate = Calendar.current.startOfDay(for: session.scheduledDate)
            return sessionDate <= today && !session.completed
        }
    }
    
    func getUpcomingSessions(days: Int = 7) -> [RevisionSession] {
        let today = Date()
        let futureDate = Calendar.current.date(byAdding: .day, value: days, to: today) ?? today
        
        return sessions.filter { session in
            session.scheduledDate > today && session.scheduledDate <= futureDate
        }.sorted { $0.scheduledDate < $1.scheduledDate }
    }
    
    func completeSession(_ session: RevisionSession, duration: Int, confidence: Int, notes: String) {
        if let index = sessions.firstIndex(where: { $0.id == session.id }) {
            sessions[index].completed = true
            sessions[index].actualDuration = duration
            sessions[index].confidence = confidence
            sessions[index].notes = notes
            
            if confidence <= 2 {
                scheduleAdditionalRevision(for: session)
            }
            
            saveData()
        }
    }
    
    private func scheduleAdditionalRevision(for session: RevisionSession) {
        let additionalSession = RevisionSession(
            id: UUID(),
            subjectId: session.subjectId,
            scheduledDate: Calendar.current.date(byAdding: .day, value: 3, to: Date()) ?? Date(),
            jDay: -1,
            completed: false,
            actualDuration: nil,
            confidence: nil,
            notes: L("session.additional_low_confidence")
        )
        sessions.append(additionalSession)
    }
    
    // MARK: - Subject Management
    func addSubject(_ subject: Subject) {
        let newSubject = Subject(
            id: UUID(),
            name: subject.name,
            category: subject.category,
            difficulty: subject.difficulty,
            estimatedDuration: subject.estimatedDuration,
            createdDate: subject.createdDate,
            firstRevisionDate: subject.firstRevisionDate,
            isCompleted: subject.isCompleted,
            completionDate: subject.completionDate
        )
        
        subjects.append(newSubject)
        
        if !CategoryManager.defaultCategoryKeys.contains(newSubject.category) &&
           newSubject.category != CategoryManager.otherCategoryKey &&
           !customCategories.contains(newSubject.category) {
            customCategories.append(newSubject.category)
        }
        
        generateRevisionsForSubject(newSubject)
        saveData()
    }
    
    func updateSubject(_ subject: Subject) {
        if let index = subjects.firstIndex(where: { $0.id == subject.id }) {
            let oldSubject = subjects[index]
            subjects[index] = subject
            
            if oldSubject.firstRevisionDate != subject.firstRevisionDate {
                sessions.removeAll { session in
                    session.subjectId == subject.id && !session.completed
                }
                generateRevisionsForSubject(subject)
            }
            
            if !CategoryManager.defaultCategoryKeys.contains(subject.category) &&
               subject.category != CategoryManager.otherCategoryKey &&
               !customCategories.contains(subject.category) {
                customCategories.append(subject.category)
            }
            
            saveData()
        }
    }
    
    func toggleSubjectCompletion(_ subject: Subject) {
        if let index = subjects.firstIndex(where: { $0.id == subject.id }) {
            subjects[index].isCompleted.toggle()
            subjects[index].completionDate = subjects[index].isCompleted ? Date() : nil
            saveData()
        }
    }
    
    func deleteSubject(_ subject: Subject) {
        subjects.removeAll { $0.id == subject.id }
        sessions.removeAll { $0.subjectId == subject.id }
        saveData()
    }
    
    private func generateRevisionsForSubject(_ subject: Subject) {
        let newSessions = JMethodScheduler.generateRevisionSessions(
            for: subject,
            startDate: subject.firstRevisionDate,
            intervals: jMethodIntervals
        )
        sessions.append(contentsOf: newSessions)
    }
    
    // MARK: - J-Method Configuration
    func updateJMethodIntervals(_ newIntervals: [Int]) {
        jMethodIntervals = newIntervals.sorted()
        saveData()
    }
    
    func resetAllData() {
        subjects = []
        sessions = []
        customCategories = []
        jMethodIntervals = [1, 7, 30, 90, 365]
        
        userDefaults.removeObject(forKey: subjectsKey)
        userDefaults.removeObject(forKey: sessionsKey)
        userDefaults.removeObject(forKey: categoriesKey)
        userDefaults.removeObject(forKey: jMethodKey)
        userDefaults.synchronize()
    }
    
    // MARK: - Data Persistence
     func saveData() {
        do {
            let subjectsData = try JSONEncoder().encode(subjects)
            userDefaults.set(subjectsData, forKey: subjectsKey)
            
            let sessionsData = try JSONEncoder().encode(sessions)
            userDefaults.set(sessionsData, forKey: sessionsKey)
            
            userDefaults.set(customCategories, forKey: categoriesKey)
            userDefaults.set(jMethodIntervals, forKey: jMethodKey)
            userDefaults.synchronize()
            
        } catch {
            print("Save error: \(error)")
        }
    }
    
    private func loadData() {
        if let subjectsData = userDefaults.data(forKey: subjectsKey) {
            do {
                subjects = try JSONDecoder().decode([Subject].self, from: subjectsData)
            } catch {
                subjects = []
            }
        }
        
        if let sessionsData = userDefaults.data(forKey: sessionsKey) {
            do {
                sessions = try JSONDecoder().decode([RevisionSession].self, from: sessionsData)
                
                let orphanedSessions = sessions.filter { session in
                    !subjects.contains { $0.id == session.subjectId }
                }
                
                if !orphanedSessions.isEmpty {
                    sessions.removeAll { session in
                        !subjects.contains { $0.id == session.subjectId }
                    }
                    saveData()
                }
                
            } catch {
                sessions = []
            }
        }
        
        if let savedCategories = userDefaults.array(forKey: categoriesKey) as? [String] {
            customCategories = savedCategories
        }
        
        if let savedIntervals = userDefaults.array(forKey: jMethodKey) as? [Int] {
            jMethodIntervals = savedIntervals
        }
    }
}
// MARK: - Automatic Daily Notifications
extension RevisionManager {
    
    /// Configure les vérifications automatiques quotidiennes
    func setupDailyNotifications() {
        NotificationManager.shared.scheduleDailyChecks(revisionManager: self)
    }
    
    /// Vérifie et affiche les notifications en temps réel
    func checkAndShowNotifications() {
        let overdueSessions = getOverdueSessions()
        let todaySessions = getTodaysSessions()
        
        // Notifications pour révisions en retard (1+ jour)
        let reallyOverdue = overdueSessions.filter { session in
            getDaysOverdue(for: session) >= 1
        }
        
        if !reallyOverdue.isEmpty {
            NotificationManager.shared.showOverdueNotification(
                sessions: reallyOverdue,
                revisionManager: self
            )
        }
        
        // Notifications pour révisions du jour
        if !todaySessions.isEmpty {
            NotificationManager.shared.showTodayNotification(
                sessions: todaySessions,
                revisionManager: self
            )
        }
        
        // Met à jour le badge
        NotificationManager.shared.updateAppBadge(overdueCount: overdueSessions.count)
    }
}
// MARK: - Notification Management
extension RevisionManager {
    
    /// Vérifie les sessions en retard et programme les notifications
    func checkAndScheduleOverdueNotifications() {
        let overdueSessions = getOverdueSessions()
        
        // Met à jour le badge de l'app
        NotificationManager.shared.updateAppBadge(overdueCount: overdueSessions.count)
        
        // Programme une notification si il y a des retards
        if !overdueSessions.isEmpty {
            NotificationManager.shared.scheduleOverdueNotification(
                for: overdueSessions,
                revisionManager: self
            )
        }
    }
    
    /// Programme des notifications pour toutes les sessions à venir
    func scheduleAllUpcomingNotifications() {
        let upcomingSessions = getUpcomingSessions(days: 7) // Prochains 7 jours
        
        for session in upcomingSessions {
            if let subject = subjects.first(where: { $0.id == session.subjectId }) {
                // Notification 1 heure avant chaque session
                NotificationManager.shared.scheduleSessionReminder(
                    for: session,
                    subject: subject,
                    minutesBefore: 60
                )
            }
        }
    }
    
    /// Appelé quand une session est complétée - annule sa notification
    func completeSessionWithNotification(_ session: RevisionSession, duration: Int, confidence: Int, notes: String) {
        // Votre logique existante
        completeSession(session, duration: duration, confidence: confidence, notes: notes)
        
        // Annule la notification pour cette session
        NotificationManager.shared.cancelSessionNotification(for: session.id)
        
        // Remet à jour les notifications générales
        checkAndScheduleOverdueNotifications()
    }
    
    /// Met à jour toutes les notifications lors de changements
    func updateAllNotifications() {
        // Annule toutes les notifications existantes
        NotificationManager.shared.cancelAllNotifications()
        
        // Reprogramme selon l'état actuel
        checkAndScheduleOverdueNotifications()
        scheduleAllUpcomingNotifications()
        
        // Programme le rappel quotidien
        NotificationManager.shared.scheduleDailyReminder()
    }
}
// MARK: - ContentView
struct ContentView: View {
    @StateObject private var revisionManager = RevisionManager()
    @StateObject private var languageManager = LanguageManager.shared
    @StateObject private var notificationManager = NotificationManager.shared
    @Environment(\.scenePhase) var scenePhase
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @EnvironmentObject var backgroundManager: BackgroundManager
    @ObservedObject private var releaseNotesManager = ReleaseNotesManager.shared
    @StateObject private var themeManager = ThemeManager.shared
    @StateObject private var announcementManager = AnnouncementManager.shared
    @State private var selectedTab = 0
    @State private var hasShownStartupAd = false
    @State private var hasAttemptedStartupAd = false
    @State private var showingSplash = true
    
    var body: some View {
        ZStack {
            // ✅ Contenu principal de l'app
            mainContent
            
            // ✅ Splash screen par-dessus
            if showingSplash {
                SplashScreenView {
                    withAnimation(.easeOut(duration: 0.5)) {
                        showingSplash = false
                    }
                }
                .transition(.opacity)
                .zIndex(999)
            }
        }
    }

    // ✅ Contenu principal extrait en propriété computed
    private var mainContent: some View {
        ZStack {
            AppBackground()

            // iPad en largeur régulière : rail latéral + mise en page large.
            // iPhone (et iPad en multitâche étroit) : barre d'onglets d'origine.
            if PadLayout.isActive(horizontalSizeClass) {
                PadRootView(selectedTab: $selectedTab)
            } else {
                phoneContent
            }

            // ✅ Overlay d'aide
            HelpOverlayView()
            
            // ✅ AJOUT : Release Notes overlay
            if releaseNotesManager.shouldShowReleaseNotes {
                ReleaseNotesView {
                    // Action de fermeture (optionnelle)
                }
                .transition(.move(edge: .bottom).combined(with: .opacity))
                .zIndex(1000)
            }

            // Bandeau d'annonce publique (ex. « bonne rentrée »). N'apparaît pas
            // pendant le splash ni par-dessus les nouveautés, pour ne pas empiler
            // deux messages au premier lancement d'une mise à jour.
            if let announcement = announcementManager.current,
               !showingSplash,
               !releaseNotesManager.shouldShowReleaseNotes {
                AnnouncementBannerView(announcement: announcement) {
                    announcementManager.dismissCurrent()
                }
                .zIndex(1001)
            }
        }
        .environmentObject(revisionManager)
        .environmentObject(languageManager)
        .environmentObject(notificationManager)
        // Le fond décide de la couleur du texte quand il a une luminosité fixe
        // (pastels clairs, nuit étoilée) ; sinon on suit le thème de l'utilisateur.
        // Évite les titres blancs sur fond clair en mode nuit.
        .preferredColorScheme(backgroundManager.effectiveColorScheme(theme: themeManager.currentTheme))
        .onReceive(languageManager.$currentLanguage) { _ in }
        .onAppear {
            // ✅ AJOUT : Vérifier les release notes au démarrage
            ReleaseNotesManager.shared.checkForNewVersion()
            
            setupNotifications()
            AdMobManager.shared.initialize()
            showStartupAdIfNeeded()

            // Va chercher une éventuelle annonce publique (message à tous les
            // utilisateurs), affichée en bandeau une fois le splash terminé.
            announcementManager.fetchIfNeeded()
        }
        .onReceive(Timer.publish(every: 60, on: .main, in: .common).autoconnect()) { _ in
            revisionManager.checkAndScheduleOverdueNotifications()
        }
    }

    // Mise en page iPhone : mêmes vues que l'iPad, resserrées sur une colonne,
    // avec la barre d'onglets du bas au lieu du rail latéral.
    private var phoneContent: some View {
        VStack(spacing: 0) {
            Group {
                switch selectedTab {
                case 0: PadTodayView(selectedTab: $selectedTab)
                case 1: PadPlanningView()
                case 2: PadSubjectsView()
                case 3: PadStatsView()
                case 4: PadSettingsView()
                default: PadTodayView(selectedTab: $selectedTab)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            // Mesure en arrière-plan : ne contraint pas la mise en page, donc ne
            // peut pas la figer sur la largeur de l'orientation précédente.
            .padMeasuredWidth()
            .padSwipeNavigation(selectedTab: $selectedTab)

            // AdMob
            ConditionalBannerView()

            AnimatedTabView(
                selectedTab: $selectedTab,
                tabs: [
                    ("clock", L("tab.today"), 0),
                    ("calendar", L("tab.planning"), 1),
                    ("book", L("tab.subjects"), 2),
                    ("chart.bar", L("tab.stats"), 3),
                    ("gear", L("tab.settings"), 4)
                ]
            )
        }
    }

    // MODIFIÉ - Pub tous les 3 lancements
    private func showStartupAdIfNeeded() {
        guard !hasShownStartupAd else { return }
        hasShownStartupAd = true
        
        // Vérifier si on doit afficher selon le compteur
        guard StartupAdManager.shared.shouldShowStartupAd() else {
            return
        }
        
        // Première tentative après 4 secondes (temps pour le chargement)
        DispatchQueue.main.asyncAfter(deadline: .now() + 4.0) {
            if AdMobManager.shared.isStartupInterstitialReady {
                self.showInterstitialAd()
            } else {
                print("⏳ Pub pas prête, retry dans 2 secondes...")
                // Seconde tentative après 2 secondes supplémentaires
                DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
                    if AdMobManager.shared.isStartupInterstitialReady {
                        self.showInterstitialAd()
                    } else {
                        print("❌ Pub toujours pas prête après 6 secondes, abandon")
                    }
                }
            }
        }
    }
    
    // NOUVEAU - Gérer les changements d'état de l'app
    private func handleScenePhaseChange(_ newPhase: ScenePhase) {
        switch newPhase {
        case .inactive:
            // L'app va passer en arrière-plan
            print("📱 App devient inactive")
            
        case .background:
            // L'app est en arrière-plan, afficher la pub de sortie
            print("📱 App en arrière-plan")
            showExitAdIfNeeded()
            
        case .active:
            // L'app revient au premier plan
            print("📱 App active")
            // Recharger l'interstitiel pour la prochaine fois
            AdMobManager.shared.loadInterstitialAd()
            
        @unknown default:
            break
        }
    }
    
    // NOUVEAU - Afficher la pub de sortie
    private func showExitAdIfNeeded() {
        // Vérifier si on doit afficher selon le compteur
        guard StartupAdManager.shared.shouldShowExitAd() else {
            return
        }
        
        // Petit délai pour laisser l'animation de fermeture
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            showInterstitialAd()
        }
    }
    
    // NOUVEAU - Fonction centralisée pour afficher l'interstitiel
    private func showInterstitialAd() {
        // Double vérification : utilisateur premium ?
        guard !PurchaseManager.shared.hasRemovedAds else {
            print("⏭️ Utilisateur premium, pas de pub")
            return
        }
        
        // Vérifier que l'ad est prête
        guard AdMobManager.shared.isStartupInterstitialReady else {
            print("⏳ Pub pas encore prête")
            return
        }
        
        // Afficher la pub
        if let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
           let rootViewController = windowScene.windows.first?.rootViewController {
            AdMobManager.shared.showStartupInterstitial(from: rootViewController)
        }
    }
    
    private func setupNotifications() {
        Task {
            let granted = await notificationManager.requestPermission()
            if granted {
                revisionManager.setupDailyNotifications()
                revisionManager.checkAndShowNotifications()
            }
        }
    }
}

struct BackgroundSettingsView: View {
    @EnvironmentObject var backgroundManager: BackgroundManager
    @ObservedObject private var adMobManager = AdMobManager.shared
    @Environment(\.presentationMode) var presentationMode
    @State private var showAdNotReadyAlert = false

    /// Sélectionne un fond. Pour un fond premium, une pub récompensée est affichée
    /// à CHAQUE sélection ; le fond n'est appliqué qu'une fois la pub regardée.
    private func select(_ background: BackgroundManager.BackgroundType) {
        guard backgroundManager.requiresAd(for: background) else {
            withAnimation(.easeInOut(duration: 0.5)) {
                backgroundManager.setBackground(background)
            }
            return
        }

        guard let vc = ConsentManager.topViewController() else { return }
        let shown = adMobManager.showRewardedAd(from: vc) {
            DispatchQueue.main.async {
                withAnimation(.easeInOut(duration: 0.5)) {
                    backgroundManager.setBackground(background)
                }
            }
        }
        if !shown {
            // Filet de sécurité : aucune pub disponible → on applique quand même le fond.
            withAnimation(.easeInOut(duration: 0.5)) {
                backgroundManager.setBackground(background)
            }
        }
    }

    var body: some View {
        NavigationView {
            ScrollView(.vertical) {
                VStack(spacing: ModernDesign.Spacing.lg) {
                    VStack(spacing: ModernDesign.Spacing.sm) {
                        ZStack {
                            Circle()
                                .fill(LinearGradient(colors: [ModernDesign.Colors.primary.opacity(0.2), ModernDesign.Colors.primary.opacity(0.1)], startPoint: .topLeading, endPoint: .bottomTrailing))
                                .frame(width: 80, height: 80)
                            
                            Image(systemName: "paintbrush.fill")
                                .font(.system(size: 40))
                                .foregroundColor(ModernDesign.Colors.primary)
                        }
                        
                        Text(L("settings.background"))
                            .font(.system(size: 24, weight: .bold, design: .rounded))
                        
                        Text(L("settings.background.subtitle"))
                            .font(.system(size: 16, weight: .medium))
                            .foregroundColor(.secondary)
                    }
                    .padding(.top, ModernDesign.Spacing.lg)
                    
                    VStack(spacing: ModernDesign.Spacing.md) {
                        ForEach(BackgroundManager.BackgroundType.allCases, id: \.self) { background in
                            ModernCard {
                                HStack {
                                    // Aperçu du fond d'écran
                                    RoundedRectangle(cornerRadius: ModernDesign.CornerRadius.sm)
                                        .fill(background.previewColor)
                                        .frame(width: 50, height: 50)
                                        .overlay(
                                            RoundedRectangle(cornerRadius: ModernDesign.CornerRadius.sm)
                                                .stroke(background == backgroundManager.currentBackground ? ModernDesign.Colors.primary : Color.clear, lineWidth: 3)
                                        )
                                    
                                    VStack(alignment: .leading, spacing: ModernDesign.Spacing.xs) {
                                        Text(background.displayName)
                                            .font(.system(size: 16, weight: .bold))
                                            .foregroundColor(.primary)
                                        
                                        if background == backgroundManager.currentBackground {
                                            Text(L("categories.default_badge"))
                                                .font(.system(size: 14, weight: .medium))
                                                .foregroundColor(ModernDesign.Colors.primary)
                                        }
                                    }
                                    
                                    Spacer()

                                    if background == backgroundManager.currentBackground {
                                        Image(systemName: "checkmark.circle.fill")
                                            .foregroundColor(ModernDesign.Colors.primary)
                                            .font(.system(size: 24))
                                    } else if backgroundManager.requiresAd(for: background) {
                                        HStack(spacing: 4) {
                                            Image(systemName: "play.rectangle.fill")
                                            Text(L("reward.unlock"))
                                        }
                                        .font(.system(size: 13, weight: .semibold))
                                        .foregroundColor(ModernDesign.Colors.warning)
                                    }
                                }
                                .contentShape(Rectangle())
                                .onTapGesture {
                                    select(background)
                                }
                            }
                        }
                    }
                    .padding(.horizontal, ModernDesign.Spacing.lg)
                    
                }
                .padding(.bottom, ModernDesign.Spacing.lg)
            }
            .navigationTitle(L("settings.background"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(L("alert.close")) {
                        presentationMode.wrappedValue.dismiss()
                    }
                    .fontWeight(.semibold)
                }
            }
        }
        .alert(L("reward.ad_not_ready.title"), isPresented: $showAdNotReadyAlert) {
            Button(L("alert.ok"), role: .cancel) {}
        } message: {
            Text(L("reward.ad_not_ready.message"))
        }
    }
}

// MARK: - Modern Views
struct ModernTodayView: View {
    @EnvironmentObject var revisionManager: RevisionManager
    @State private var showTimer = false
    @State private var timerSubject: Subject?

    
    var body: some View {
        ZStack {  // ✅ AJOUT : ZStack pour le bouton flottant
            ScrollView(.vertical) {
                VStack(spacing: ModernDesign.Spacing.lg) {
                    VStack(alignment: .leading, spacing: ModernDesign.Spacing.sm) {
                        HStack {
                            VStack(alignment: .leading) {
                                Text(L("today.greeting"))
                                    .font(.system(size: 32, weight: .bold, design: .rounded))
                                    .foregroundColor(.primary)
                                
                                Text(L("today.subtitle"))
                                    .font(.system(size: 16, weight: .medium))
                                    .foregroundColor(.secondary)
                            }
                            HStack {
                                
                                HelpButton(tip: .todayOverview, size: 22)
                            }
                            
                            Spacer()
                            
                            VStack {
                                Circle()
                                    .fill(revisionManager.getTodaysSessions().isEmpty ? ModernDesign.Colors.success : ModernDesign.Colors.warning)
                                    .frame(width: 12, height: 12)
                                    .scaleEffect(revisionManager.getTodaysSessions().isEmpty ? 1.2 : 1.0)
                                    .animation(.easeInOut(duration: 1.0).repeatForever(autoreverses: true), value: revisionManager.getTodaysSessions().isEmpty)
                                
                                Text("\(revisionManager.getTodaysSessions().count)")
                                    .font(.system(size: 20, weight: .bold))
                                    .foregroundColor(.primary)
                            }
                        }
                    }
                    .padding(.horizontal, ModernDesign.Spacing.lg)
                    .padding(.top, ModernDesign.Spacing.lg)
                    
                    if revisionManager.getTodaysSessions().isEmpty {
                        VStack(spacing: ModernDesign.Spacing.lg) {
                            Spacer()
                            
                            ZStack {
                                Circle()
                                    .fill(LinearGradient(colors: [ModernDesign.Colors.success.opacity(0.2), ModernDesign.Colors.success.opacity(0.1)], startPoint: .topLeading, endPoint: .bottomTrailing))
                                    .frame(width: 120, height: 120)
                                
                                Image(systemName: "checkmark.circle.fill")
                                    .font(.system(size: 60, weight: .medium))
                                    .foregroundColor(ModernDesign.Colors.success)
                            }
                            
                            VStack(spacing: ModernDesign.Spacing.sm) {
                                Text(L("today.all_done"))
                                    .font(.system(size: 24, weight: .bold, design: .rounded))
                                    .multilineTextAlignment(.center)
                                    .foregroundColor(.primary)
                                
                                Text(L("today.all_done.subtitle"))
                                    .font(.system(size: 16, weight: .medium))
                                    .multilineTextAlignment(.center)
                                    .foregroundColor(.secondary)
                                    .padding(.horizontal, ModernDesign.Spacing.lg)
                            }
                            
                            // ✅ AJOUT : Bouton Timer même quand il n'y a pas de sessions
                            Button {
                                timerSubject = nil
                                showTimer = true
                            } label: {
                                HStack {
                                    Image(systemName: "timer")
                                        .font(.system(size: 18, weight: .semibold))
                                    Text("Timer Libre")
                                        .font(.system(size: 16, weight: .semibold))
                                }
                                .foregroundColor(.white)
                                .padding(.horizontal, 24)
                                .padding(.vertical, 12)
                                .background(
                                    LinearGradient(
                                        colors: [Color.orange, Color.red],
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    )
                                )
                                .cornerRadius(25)
                                .shadow(color: .orange.opacity(0.4), radius: 10, x: 0, y: 5)
                            }
                            .padding(.top, ModernDesign.Spacing.md)
                            
                            Spacer()
                        }
                    } else {
                        LazyVStack(spacing: ModernDesign.Spacing.md) {
                            ForEach(revisionManager.getTodaysSessions()) { session in
                                ModernSessionCardView(session: session, onTimerTap: {
                                    // ✅ AJOUT : Action timer pour chaque session
                                    if let subject = revisionManager.subjects.first(where: { $0.id == session.subjectId }) {
                                        timerSubject = subject
                                        showTimer = true
                                    }
                                })
                                .transition(.scale.combined(with: .opacity))
                            }
                        }
                        .padding(.horizontal, ModernDesign.Spacing.lg)
                    }
                }
                .padding(.bottom, 80) // ✅ AJOUT : Espace pour le bouton flottant
            }
            
            // ✅ AJOUT : Bouton Timer Flottant (toujours visible)
            VStack {
                Spacer()
                HStack {
                    Spacer()
                    FloatingTimerButton {
                        timerSubject = nil // Timer libre
                        showTimer = true
                    }
                    .padding(.trailing, 20)
                    .padding(.bottom, 20)
                }
            }
        }
        // ✅ AJOUT : Sheet pour afficher le timer
        .sheet(isPresented: $showTimer) {
            if let subject = timerSubject {
                RevisionTimerView(subject: subject)
            } else {
                RevisionTimerView(subject: nil)
            }
        }
    }
}

// ✅ AJOUT : Composant Bouton Flottant
struct FloatingTimerButton: View {
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            ZStack {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [Color.orange, Color.red],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 56, height: 56)
                    .shadow(color: .orange.opacity(0.5), radius: 10, x: 0, y: 5)
                
                Image(systemName: "timer")
                    .font(.system(size: 24, weight: .semibold))
                    .foregroundColor(.white)
            }
        }
    }
}

struct ModernSessionCardView: View {
    let session: RevisionSession
    let onTimerTap: () -> Void  // ✅ Callback pour le timer
    @EnvironmentObject var revisionManager: RevisionManager
    @State private var showingCompletion = false
    
    var subject: Subject? {
        revisionManager.subjects.first(where: { $0.id == session.subjectId })
    }
    
    var body: some View {
        ModernCard(padding: ModernDesign.Spacing.md) {
            VStack(spacing: ModernDesign.Spacing.md) {
                HStack(alignment: .top) {
                    // Icône de la matière
                    ZStack {
                        Circle()
                            .fill(getDifficultyGradient(subject?.difficulty ?? 3))
                            .frame(width: 50, height: 50)
                        
                        Image(systemName: getCategoryIcon(subject?.category ?? ""))
                            .font(.system(size: 24, weight: .medium))
                            .foregroundColor(.white)
                    }
                    
                    // Informations
                    VStack(alignment: .leading, spacing: ModernDesign.Spacing.xs) {
                        Text(subject?.name ?? L("common.unknown_subject"))
                            .font(.system(size: 18, weight: .bold))
                            .foregroundColor(.primary)
                        
                        // ✅ CORRECTION : Utiliser CategoryManager.displayName
                        if let category = subject?.category {
                            Text(CategoryManager.displayName(for: category))
                                .font(.system(size: 14, weight: .medium))
                                .foregroundColor(.secondary)
                        }
                        
                        HStack(spacing: ModernDesign.Spacing.xs) {
                            Image(systemName: "clock")
                                .font(.system(size: 12))
                            Text("\(subject?.estimatedDuration ?? 0) \(L("common.minutes"))")
                                .font(.system(size: 12))
                        }
                        .foregroundColor(.secondary)
                    }
                    
                    Spacer()
                    
                    // Badge J+
                    Text("J+\(session.jDay)")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(ModernDesign.Colors.primary)
                        .cornerRadius(12)
                }
                
                // Boutons d'action
                HStack(spacing: ModernDesign.Spacing.sm) {
                    // Bouton Réviser (ton code existant)
                    GradientButton(
                        L("today.revise_button"),
                        icon: "book.fill",
                        gradient: LinearGradient(
                            colors: [ModernDesign.Colors.primary, ModernDesign.Colors.accent],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    ) {
                        showingCompletion = true                     }
                    
                    // ✅ Bouton Timer
                    Button {
                        onTimerTap()
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "timer")
                                .font(.system(size: 14, weight: .semibold))
                            Text("Timer")
                                .font(.system(size: 14, weight: .semibold))
                        }
                        .foregroundColor(.white)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                        .background(
                            LinearGradient(
                                colors: [Color.orange, Color.red],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .cornerRadius(ModernDesign.CornerRadius.sm)
                        .shadow(color: .orange.opacity(0.3), radius: 6, x: 0, y: 3)
                    }
                }
            }
        }
        .sheet(isPresented: $showingCompletion) {
            ModernCompletionView(session: session)
                .environmentObject(revisionManager)
        }
    
    }
    
    // Fonctions helper (ton code existant)
    private func getDifficultyGradient(_ difficulty: Int) -> LinearGradient {
        switch difficulty {
        case 1: return LinearGradient(colors: [Color.green, Color.mint], startPoint: .topLeading, endPoint: .bottomTrailing)
        case 2: return LinearGradient(colors: [Color.blue, Color.cyan], startPoint: .topLeading, endPoint: .bottomTrailing)
        case 3: return LinearGradient(colors: [Color.orange, Color.yellow], startPoint: .topLeading, endPoint: .bottomTrailing)
        case 4: return LinearGradient(colors: [Color.red, Color.orange], startPoint: .topLeading, endPoint: .bottomTrailing)
        default: return LinearGradient(colors: [Color.purple, Color.pink], startPoint: .topLeading, endPoint: .bottomTrailing)
        }
    }
    
    private func getCategoryIcon(_ category: String) -> String {
        // Utilise les CLÉS, pas les noms traduits
        switch category {
        case "anatomy":
            return "figure.stand"
        case "physiology":
            return "heart.fill"
        case "biochemistry":
            return "drop.fill"
        case "biophysics":
            return "atom"
        case "biostatistics":
            return "chart.bar.fill"
        default:
            return "book.fill"
        }
    }
}

struct ModernCompletionView: View {
    let session: RevisionSession
    @EnvironmentObject var revisionManager: RevisionManager
    @Environment(\.presentationMode) var presentationMode
    
    @State private var duration = ""
    @State private var confidence = 3
    @State private var notes = ""
    
    var body: some View {
        NavigationView {
            ScrollView(.vertical) {
                VStack(spacing: ModernDesign.Spacing.lg) {
                    VStack(spacing: ModernDesign.Spacing.sm) {
                        ZStack {
                            Circle()
                                .fill(LinearGradient(colors: [ModernDesign.Colors.success.opacity(0.2), ModernDesign.Colors.success.opacity(0.1)], startPoint: .topLeading, endPoint: .bottomTrailing))
                                .frame(width: 80, height: 80)
                            
                            Image(systemName: "checkmark.circle.fill")
                                .font(.system(size: 40))
                                .foregroundColor(ModernDesign.Colors.success)
                        }
                        
                        Text(L("completion.title"))
                            .font(.system(size: 24, weight: .bold, design: .rounded))
                        
                        Text(L("completion.subtitle"))
                            .font(.system(size: 16, weight: .medium))
                            .foregroundColor(.secondary)
                    }
                    .padding(.top, ModernDesign.Spacing.lg)
                    
                    VStack(spacing: ModernDesign.Spacing.lg) {
                        ModernCard {
                            VStack(alignment: .leading, spacing: ModernDesign.Spacing.sm) {
                                HStack {
                                    Image(systemName: "timer")
                                        .foregroundColor(ModernDesign.Colors.primary)
                                    Text(L("completion.duration"))
                                        .font(.system(size: 16, weight: .semibold))
                                    Spacer()
                                }
                                
                                TextField(L("completion.duration.placeholder"), text: $duration)
                                    .keyboardType(.numberPad)
                                    .textFieldStyle(.roundedBorder)
                            }
                        }
                        
                        ModernCard {
                            VStack(alignment: .leading, spacing: ModernDesign.Spacing.md) {
                                HStack {
                                    Image(systemName: "star.fill")
                                        .foregroundColor(ModernDesign.Colors.warning)
                                    Text(L("completion.confidence"))
                                        .font(.system(size: 16, weight: .semibold))
                                    Spacer()
                                }
                                
                                VStack(spacing: ModernDesign.Spacing.sm) {
                                    HStack {
                                        ForEach(1...5, id: \.self) { level in
                                            Button(action: {
                                                withAnimation(.spring()) {
                                                    confidence = level
                                                }
                                            }) {
                                                Image(systemName: level <= confidence ? "star.fill" : "star")
                                                    .foregroundColor(level <= confidence ? ModernDesign.Colors.warning : .secondary)
                                                    .font(.system(size: 24))
                                                    .scaleEffect(level <= confidence ? 1.1 : 1.0)
                                            }
                                        }
                                    }
                                    
                                    Text(confidenceText)
                                        .font(.system(size: 14, weight: .medium))
                                        .foregroundColor(.secondary)
                                }
                            }
                        }
                        
                        ModernCard {
                            VStack(alignment: .leading, spacing: ModernDesign.Spacing.sm) {
                                HStack {
                                    Image(systemName: "note.text")
                                        .foregroundColor(ModernDesign.Colors.secondary)
                                    Text(L("completion.notes"))
                                        .font(.system(size: 16, weight: .semibold))
                                    Spacer()
                                }
                                
                                TextEditor(text: $notes)
                                    .frame(height: 100)
                                    .padding(ModernDesign.Spacing.sm)
                                    .background(ModernDesign.Colors.surfaceBackground, in: RoundedRectangle(cornerRadius: ModernDesign.CornerRadius.sm))
                            }
                        }
                        
                    }
                    .padding(.horizontal, ModernDesign.Spacing.lg)
                    .padding(.bottom, ModernDesign.Spacing.lg)
                }
            }
            // Le clavier numérique n'a pas de touche de retour : sans ça, il recouvre
            // le bas de la vue et l'enregistrement devient inatteignable.
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle(L("completion.title"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L("alert.cancel")) {
                        presentationMode.wrappedValue.dismiss()
                    }
                }
                // Épinglé en haut : toujours visible, sans avoir à faire défiler.
                ToolbarItem(placement: .confirmationAction) {
                    Button(L("common.done")) { save() }
                        .fontWeight(.semibold)
                }
            }
        }
    }

    private func save() {
        revisionManager.completeSession(
            session,
            duration: Int(duration) ?? 0,
            confidence: confidence,
            notes: notes
        )
        presentationMode.wrappedValue.dismiss()
    }
    
    private var confidenceText: String {
        switch confidence {
        case 1: return L("confidence.very_low")
        case 2: return L("confidence.low")
        case 3: return L("confidence.medium")
        case 4: return L("confidence.good")
        case 5: return L("confidence.excellent")
        default: return ""
        }
    }
}

struct ModernPlanningView: View {
    @EnvironmentObject var revisionManager: RevisionManager
    @State private var showMonthlyCalendar = false
    
    // ✅ SESSIONS DES 30 PROCHAINS JOURS (NON COMPLÉTÉES)
    var upcomingSessions: [RevisionSession] {
        let now = Date()
        let calendar = Calendar.current
        
        // Début de la journée actuelle (00:00)
        let startOfToday = calendar.startOfDay(for: now)
        
        // Dans 30 jours
        let futureDate = calendar.date(byAdding: .day, value: 30, to: startOfToday) ?? now
        
        return revisionManager.sessions
            .filter { session in
                // Session non complétée
                !session.completed &&
                // Dans les 30 prochains jours
                session.scheduledDate >= startOfToday &&
                session.scheduledDate <= futureDate
            }
            .sorted { $0.scheduledDate < $1.scheduledDate }
    }
    
    // ✅ SESSIONS GROUPÉES PAR DATE
    var groupedSessions: [(date: Date, sessions: [RevisionSession])] {
        let calendar = Calendar.current
        let grouped = Dictionary(grouping: upcomingSessions) { session in
            calendar.startOfDay(for: session.scheduledDate)
        }
        return grouped.sorted { $0.key < $1.key }
            .map { (date: $0.key, sessions: $0.value) }
    }
    
    var body: some View {
        NavigationView {
            ZStack(alignment: .top) {
                Color(.systemGroupedBackground).ignoresSafeArea()
                
                VStack(spacing: 0) {
                    // Header avec bouton Vue Mensuelle
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(L("planning.title"))
                                .font(.system(size: 32, weight: .bold))
                            Text(L("planning.subtitle"))
                                .font(.system(size: 14))
                                .foregroundColor(.secondary)
                        }
                        
                        Spacer()
                        
                        Button {
                            showMonthlyCalendar = true
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: "calendar")
                                    .font(.system(size: 14, weight: .semibold))
                                Text(L("calendar.month_button"))                                    .font(.system(size: 14, weight: .semibold))
                            }
                            .foregroundColor(.white)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 8)
                            .background(
                                LinearGradient(
                                    colors: [Color.blue, Color.purple],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .cornerRadius(20)
                            .shadow(color: .blue.opacity(0.3), radius: 8, x: 0, y: 4)
                        }
                    }
                    .padding(.horizontal, ModernDesign.Spacing.lg)
                    .padding(.top, ModernDesign.Spacing.md)
                    .padding(.bottom, ModernDesign.Spacing.sm)
                    
                    // ✅ AFFICHAGE DES SESSIONS
                    if upcomingSessions.isEmpty {
                        // Message vide
                        VStack(spacing: 20) {
                            Spacer()
                            
                            Image(systemName: "calendar.badge.exclamationmark")
                                .font(.system(size: 60))
                                .foregroundColor(.secondary)
                            
                            Text(L("planning.no_sessions"))
                                .font(.title2)
                                .fontWeight(.bold)
                            
                            Text(L("planning.no_sessions.subtitle"))
                                .foregroundColor(.secondary)
                                .multilineTextAlignment(.center)
                                .padding(.horizontal, 40)
                            
                            Spacer()
                        }
                    } else {
                        // Liste des sessions groupées par jour
                        ScrollView {
                            LazyVStack(spacing: ModernDesign.Spacing.md) {
                                ForEach(groupedSessions, id: \.date) { group in
                                    VStack(alignment: .leading, spacing: ModernDesign.Spacing.sm) {
                                        // Header de date
                                        Text(formatDate(group.date))
                                            .font(.system(size: 16, weight: .bold))
                                            .foregroundColor(.primary)
                                            .padding(.horizontal, ModernDesign.Spacing.lg)
                                            .padding(.top, ModernDesign.Spacing.sm)
                                        
                                        // Sessions de ce jour
                                        ForEach(group.sessions) { session in
                                            PlanningSessionCard(session: session)
                                                .padding(.horizontal, ModernDesign.Spacing.lg)
                                        }
                                    }
                                }
                            }
                            .padding(.vertical, ModernDesign.Spacing.md)
                        }
                    }
                }
            }
            .sheet(isPresented: $showMonthlyCalendar) {
                NavigationView {
                    MonthlyCalendarView()
                        .navigationTitle(L("calendar.title"))
                        .navigationBarTitleDisplayMode(.inline)
                        .toolbar {
                            ToolbarItem(placement: .navigationBarTrailing) {
                                Button {
                                    showMonthlyCalendar = false
                                } label: {
                                    Image(systemName: "xmark.circle.fill")
                                        .foregroundColor(.secondary)
                                }
                            }
                        }
                }
            }
        }
    }
    
    // ✅ FORMATER LA DATE
    private func formatDate(_ date: Date) -> String {
        let calendar = Calendar.current
        let now = Date()
        
        if calendar.isDateInToday(date) {
            return L("date.today")
        } else if calendar.isDateInTomorrow(date) {
            return L("date.tomorrow")
        } else {
            let formatter = DateFormatter()
            formatter.locale = Locale.current
            formatter.dateFormat = "EEEE d MMMM"
            return formatter.string(from: date).capitalized
        }
    }
}
struct PlanningSessionCard: View {
    let session: RevisionSession
    @EnvironmentObject var revisionManager: RevisionManager
    @State private var showingCompletion = false
    
    var subject: Subject? {
        revisionManager.subjects.first(where: { $0.id == session.subjectId })
    }
    
    var body: some View {
        ModernCard(padding: ModernDesign.Spacing.md) {
            HStack(spacing: ModernDesign.Spacing.md) {
                // Icône
                ZStack {
                    Circle()
                        .fill(getDifficultyGradient(subject?.difficulty ?? 3))
                        .frame(width: 50, height: 50)
                    
                    Image(systemName: getCategoryIcon(subject?.category ?? ""))
                        .font(.system(size: 20, weight: .medium))
                        .foregroundColor(.white)
                }
                
                // Infos
                VStack(alignment: .leading, spacing: 4) {
                    Text(subject?.name ?? L("common.unknown_subject"))
                        .font(.system(size: 16, weight: .bold))
                    
                    if let category = subject?.category {
                        Text(CategoryManager.displayName(for: category))
                            .font(.system(size: 13, weight: .medium))
                            .foregroundColor(.secondary)
                    }
                }
                
                Spacer()
                
                // Badge J+
                Text("J+\(session.jDay)")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(.white)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(ModernDesign.Colors.primary)
                    .cornerRadius(8)
            }
        }
        .onTapGesture {
            showingCompletion = true
        }
        .sheet(isPresented: $showingCompletion) {
            ModernCompletionView(session: session)
                .environmentObject(revisionManager)
        }
    }
    
    private func getDifficultyGradient(_ difficulty: Int) -> LinearGradient {
        switch difficulty {
        case 1: return LinearGradient(colors: [Color.green, Color.mint], startPoint: .topLeading, endPoint: .bottomTrailing)
        case 2: return LinearGradient(colors: [Color.blue, Color.cyan], startPoint: .topLeading, endPoint: .bottomTrailing)
        case 3: return LinearGradient(colors: [Color.orange, Color.yellow], startPoint: .topLeading, endPoint: .bottomTrailing)
        case 4: return LinearGradient(colors: [Color.red, Color.orange], startPoint: .topLeading, endPoint: .bottomTrailing)
        default: return LinearGradient(colors: [Color.purple, Color.pink], startPoint: .topLeading, endPoint: .bottomTrailing)
        }
    }
    
    private func getCategoryIcon(_ category: String) -> String {
        switch category {
        case "anatomy": return "figure.stand"
        case "physiology": return "heart.fill"
        case "biochemistry": return "drop.fill"
        case "biophysics": return "atom"
        case "biostatistics": return "chart.bar.fill"
        default: return "book.fill"
        }
    }
}
struct ModernPlanningSessionRow: View {
    let session: RevisionSession
    @EnvironmentObject var revisionManager: RevisionManager
    
    var subject: Subject? {
        revisionManager.subjects.first { $0.id == session.subjectId }
    }
    
    var body: some View {
        ModernCard(padding: ModernDesign.Spacing.md) {
            HStack {
                VStack(alignment: .leading, spacing: ModernDesign.Spacing.xs) {
                    Text(subject?.name ?? L("common.unknown_subject"))
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(.primary)
                    
                    Text(CategoryManager.displayName(for: subject?.category ?? ""))
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(ModernDesign.Colors.primary)
                }
                
                Spacer()
                
                HStack(spacing: ModernDesign.Spacing.md) {
                    VStack(alignment: .trailing, spacing: ModernDesign.Spacing.xs) {
                        Text("J+\(session.jDay)")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(.white)
                            .padding(.horizontal, ModernDesign.Spacing.sm)
                            .padding(.vertical, ModernDesign.Spacing.xs)
                            .background(jDayColor, in: RoundedRectangle(cornerRadius: ModernDesign.CornerRadius.sm))
                        
                        if let duration = subject?.estimatedDuration {
                            Text("\(duration) " + L("common.minutes"))
                                .font(.system(size: 12, weight: .medium))
                                .foregroundColor(.secondary)
                        }
                        
                        if let subject = subject {
                            HStack(spacing: 2) {
                                ForEach(1...5, id: \.self) { level in
                                    Circle()
                                        .fill(level <= subject.difficulty ? ModernDesign.Colors.warning : Color.gray.opacity(0.3))
                                        .frame(width: 4, height: 4)
                                }
                            }
                        }
                    }
                }
            }
        }
    }
    
    private var jDayColor: Color {
        switch session.jDay {
        case 1: return ModernDesign.Colors.primary
        case 7: return ModernDesign.Colors.warning
        case 30: return Color.purple
        case 90: return ModernDesign.Colors.danger
        case 365: return ModernDesign.Colors.success
        default: return Color.gray
        }
    }
}

struct ModernSubjectsView: View {
    @EnvironmentObject var revisionManager: RevisionManager
    @State private var showingAddSubject = false
    @State private var showingCategoriesManager = false
    @State private var searchText = ""
    
    var filteredSubjects: [Subject] {
        if searchText.isEmpty {
            return revisionManager.subjects
        }
        return revisionManager.subjects.filter { subject in
            subject.name.localizedCaseInsensitiveContains(searchText) ||
            CategoryManager.displayName(for: subject.category).localizedCaseInsensitiveContains(searchText)
        }
    }
    
    var body: some View {
        NavigationStack {
            ScrollView(.vertical) {
                VStack(spacing: ModernDesign.Spacing.lg) {
                    VStack(alignment: .leading, spacing: ModernDesign.Spacing.sm) {
                        HStack {
                            VStack(alignment: .leading) {
                                Text(L("subjects.title"))
                                    .font(.system(size: 32, weight: .bold, design: .rounded))
                                    .foregroundColor(.primary)
                                
                                Text(L("subjects.subtitle"))
                                    .font(.system(size: 16, weight: .medium))
                                    .foregroundColor(.secondary)
                            }
                            
                            Spacer()
                            
                            VStack(spacing: ModernDesign.Spacing.xs) {
                              
                                Button {
                                    showingAddSubject = true
                                } label: {
                                    Image(systemName: "plus.circle.fill")
                                        .font(.system(size: 28))
                                        .foregroundColor(ModernDesign.Colors.primary)
                                }
                                 Button {
                                    showingCategoriesManager = true
                                } label: {
                                    Image(systemName: "folder.fill")
                                        .font(.system(size: 24))
                                        .foregroundColor(ModernDesign.Colors.secondary)
                                }
                                HStack {
                                     
                                    HelpButton(tip: .todayOverview, size: 22)
                                }
                            }
                        }
                    }
                    .padding(.horizontal, ModernDesign.Spacing.lg)
                    .padding(.top, ModernDesign.Spacing.lg)
                    
                    LazyVStack(spacing: ModernDesign.Spacing.md) {
                        ForEach(filteredSubjects) { subject in
                            ModernSubjectCard(subject: subject)
                        }
                    }
                    .padding(.horizontal, ModernDesign.Spacing.lg)
                    
                    // ✅ Message si aucun résultat
                    if !searchText.isEmpty && filteredSubjects.isEmpty {
                        VStack(spacing: ModernDesign.Spacing.md) {
                            Image(systemName: "magnifyingglass")
                                .font(.system(size: 48))
                                .foregroundColor(.secondary.opacity(0.5))
                            Text(L("subjects.search.no_results"))
                                .font(.system(size: 16, weight: .medium))
                                .foregroundColor(.secondary)
                            Text(searchText)
                                .font(.system(size: 14))
                                .foregroundColor(.secondary.opacity(0.7))
                                .italic()
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, ModernDesign.Spacing.xl)
                    }
                }
            }
            .searchable(
                text: $searchText,
                placement: .navigationBarDrawer(displayMode: .always),
                prompt: L("subjects.search.placeholder")
            )
        }
        .sheet(isPresented: $showingAddSubject) {
            ModernAddSubjectView()
        }
        .sheet(isPresented: $showingCategoriesManager) {
            ModernCategoriesManagerView()
        }
    }
    }


struct StatMiniCard: View {
    let title: String
    let value: String
    let color: Color
    
    var body: some View {
        VStack(spacing: ModernDesign.Spacing.xs) {
            Text(value)
                .font(.system(size: 24, weight: .bold))
                .foregroundColor(color)
            
            Text(title)
                .font(.system(size: 12, weight: .medium))
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(ModernDesign.Spacing.md)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: ModernDesign.CornerRadius.md))
    }
}

struct ModernSubjectCard: View {
    let subject: Subject
    @EnvironmentObject var revisionManager: RevisionManager
    @State private var showingEditView = false
    @State private var showingHistory = false

    var body: some View {
        ModernCard {
            HStack {
                Button(action: {
                    withAnimation(.spring()) {
                        revisionManager.toggleSubjectCompletion(subject)
                    }
                }) {
                    Image(systemName: subject.isCompleted ? "checkmark.circle.fill" : "circle")
                        .foregroundColor(subject.isCompleted ? ModernDesign.Colors.success : .gray)
                        .font(.system(size: 24))
                        .scaleEffect(subject.isCompleted ? 1.1 : 1.0)
                }
                .buttonStyle(PlainButtonStyle())
                
                VStack(alignment: .leading, spacing: ModernDesign.Spacing.xs) {
                    Text(subject.name)
                        .font(.system(size: 16, weight: .bold))
                        .strikethrough(subject.isCompleted)
                        .foregroundColor(subject.isCompleted ? .secondary : .primary)
                    
                    HStack {
                        Text(CategoryManager.displayName(for: subject.category))
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(.white)
                            .padding(.horizontal, ModernDesign.Spacing.sm)
                            .padding(.vertical, ModernDesign.Spacing.xs)
                            .background(ModernDesign.Colors.primary, in: RoundedRectangle(cornerRadius: ModernDesign.CornerRadius.sm))
                        
                        Text("\(subject.estimatedDuration) " + L("common.minutes"))
                            .font(.system(size: 12, weight: .medium))
                            .foregroundColor(.secondary)
                        
                        HStack(spacing: 2) {
                            ForEach(1...5, id: \.self) { level in
                                Circle()
                                    .fill(level <= subject.difficulty ? ModernDesign.Colors.warning : Color.gray.opacity(0.3))
                                    .frame(width: 6, height: 6)
                            }
                        }
                        
                        Spacer()
                        
                        Text(DateFormatter.localizedShortDate.string(from: subject.firstRevisionDate))                            .font(.system(size: 12, weight: .medium))
                            .foregroundColor(.secondary)
                    }
                }
                
                HStack(spacing: ModernDesign.Spacing.sm) {
                    // Bouton historique
                    Button {
                        showingHistory = true
                    } label: {
                        Image(systemName: "clock.arrow.circlepath")
                            .font(.system(size: 18))
                            .foregroundColor(ModernDesign.Colors.primary)
                    }
                    .buttonStyle(PlainButtonStyle())

                    // Bouton édition (existant)
                    Button {
                        showingEditView = true
                    } label: {
                        Image(systemName: "chevron.right")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundColor(.secondary)
                    }
                    .buttonStyle(PlainButtonStyle())
                }
            }
        }
        .opacity(subject.isCompleted ? 0.7 : 1.0)
        .sheet(isPresented: $showingEditView) {
            ModernEditSubjectView(subject: subject)
        }
        .sheet(isPresented: $showingHistory) {
            SubjectHistoryView(subject: subject)
                .environmentObject(revisionManager)
        }
    }
}

struct ModernStatsView: View {
    @EnvironmentObject var revisionManager: RevisionManager

    var body: some View {
        AdvancedStatsView()
            .environmentObject(revisionManager)
    }
}

struct ModernStatCard: View {
    let title: String
    let value: String
    let icon: String
    let gradient: LinearGradient
    
    var body: some View {
        ModernCard {
            HStack(spacing: ModernDesign.Spacing.md) {
                ZStack {
                    Circle()
                        .fill(gradient)
                        .frame(width: 50, height: 50)
                    
                    Image(systemName: icon)
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundColor(.white)
                }
                
                VStack(alignment: .leading, spacing: ModernDesign.Spacing.xs) {
                    Text(title)
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(.secondary)
                    
                    Text(value)
                        .font(.system(size: 28, weight: .bold, design: .rounded))
                        .foregroundColor(.primary)
                }
                
                Spacer()
            }
        }
    }
}

struct ModernSettingsView: View {
    @EnvironmentObject var revisionManager: RevisionManager
    @EnvironmentObject var languageManager: LanguageManager
    @EnvironmentObject var notificationManager: NotificationManager
    @EnvironmentObject var backgroundManager: BackgroundManager
    
    @State private var showingJMethodConfig = false
    @State private var showingCategoriesManager = false
    @State private var showingLanguageSelector = false
    @State private var showingResetAlert = false
    @State private var showingBackgroundSettings = false
    @State private var showingCloudSettings = false
    @State private var showingRemoveAds = false
    @State private var showingThemeSelector = false
    @State private var showingHelpCenter = false

    @ObservedObject var purchaseManager = PurchaseManager.shared
    @ObservedObject var rewardsManager = RewardsManager.shared
    @ObservedObject var adMobManager = AdMobManager.shared
    @State private var showRewardAdNotReady = false

    /// #1 — Regarder une pub récompensée pour obtenir 24 h sans publicité.
    private func watchAdForAdFree() {
        guard let vc = ConsentManager.topViewController() else { return }
        let shown = adMobManager.showRewardedAd(from: vc) {
            DispatchQueue.main.async {
                RewardsManager.shared.grantAdFree24h()
            }
        }
        if !shown { showRewardAdNotReady = true }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: ModernDesign.Spacing.lg) {
                VStack(alignment: .leading, spacing: ModernDesign.Spacing.sm) {
                    HStack {
                        VStack(alignment: .leading) {
                            Text(L("settings.title"))
                                .font(.system(size: 32, weight: .bold, design: .rounded))
                                .foregroundColor(.primary)
                            
                            Text(L("settings.subtitle"))
                                .font(.system(size: 16, weight: .medium))
                                .foregroundColor(.secondary)
                        }
                        
                        Spacer()
                        
                        Image(systemName: "gear")
                            .font(.system(size: 30))
                            .foregroundColor(ModernDesign.Colors.primary)
                    }
                }
                .padding(.horizontal, ModernDesign.Spacing.lg)
                .padding(.top, ModernDesign.Spacing.lg)
                
                VStack(spacing: ModernDesign.Spacing.md) {
                  
                    SettingsSection(title: L("settings.configuration")) {
                        SettingsRow(
                            icon: "calendar.badge.clock",
                            title: L("settings.j_method"),
                            subtitle: L("settings.j_method.subtitle"),
                            badge: intervalCountText(revisionManager.jMethodIntervals.count),
                            color: ModernDesign.Colors.warning
                        ) {
                            showingJMethodConfig = true
                        }
                        
                        SettingsRow(
                            icon: "folder.fill",
                            title: L("settings.categories"),
                            subtitle: L("settings.categories.subtitle"),
                            badge: categoryCountText(revisionManager.getAllCategories().count),
                            color: ModernDesign.Colors.primary
                        ) {
                            showingCategoriesManager = true
                        }
                        
                        SettingsRow(
                            icon: "icloud.fill",
                            title: L("settings.icloud"),
                            subtitle: L("settings.icloud.subtitle"),
                            color: ModernDesign.Colors.primary
                        ) {
                            showingCloudSettings = true
                        }
                        
                        SettingsRow(
                            icon: "paintbrush.fill",
                            title: L("settings.background"),
                            subtitle: L("settings.background.subtitle"),
                            badge: backgroundManager.currentBackground.displayName,
                            color: ModernDesign.Colors.accent
                        ) {
                            showingBackgroundSettings = true
                        }
                        
                        SettingsRow(
                                               icon: "paintpalette.fill",
                                               title: L("theme.title"),
                                               subtitle: L("theme.subtitle"),
                                               badge: ThemeManager.shared.currentTheme.displayName,
                                               color: ModernDesign.Colors.accent
                                           ) {
                                               showingThemeSelector = true
                                           }
                                       
                    
                        SettingsRow(
                            icon: "sparkles",
                            title: L("settings.remove_ads"),
                            subtitle: L("settings.remove_ads.subtitle"),
                            badge: purchaseManager.hasRemovedAds ? L("removeads.purchased") : nil,
                            color: ModernDesign.Colors.warning
                        ) {
                            showingRemoveAds = true
                        }

                        // #1 — 24 h sans pub contre une pub récompensée (non-premium uniquement)
                        if !purchaseManager.hasRemovedAds {
                            SettingsRow(
                                icon: "play.rectangle.fill",
                                title: L("reward.adfree.title"),
                                subtitle: rewardsManager.isAdFreeActive
                                    ? L("reward.adfree.active")
                                    : L("reward.adfree.subtitle"),
                                badge: rewardsManager.remaining(rewardsManager.adFreeUntil),
                                color: ModernDesign.Colors.success
                            ) {
                                if !rewardsManager.isAdFreeActive {
                                    watchAdForAdFree()
                                }
                            }
                        }

                        SettingsRow(
                            icon: "globe",
                            title: L("settings.language"),
                            subtitle: L("settings.language.subtitle"),
                            badge: currentLanguageDisplayName(),
                            color: ModernDesign.Colors.accent
                        ) {
                            showingLanguageSelector = true
                        }
                    }
                    
                    SettingsSection(title: L("settings.actions")) {
                        SettingsRow(
                            icon: "arrow.clockwise",
                            title: L("settings.reset"),
                            subtitle: L("settings.reset.subtitle"),
                            color: ModernDesign.Colors.danger
                        ) {
                            showingResetAlert = true
                        }
                    }
                    
                    SettingsSection(title: L("settings.information")) {
                        SettingsRow(
                            icon: "info.circle",
                            title: L("settings.version"),
                            subtitle: AppVersion.shortVersion, // ✅ Automatique depuis Info.plist
                            color: ModernDesign.Colors.secondary
                        ) {}

                        // Requis (UE) : permettre de rouvrir ses choix de consentement
                        if ConsentManager.shared.isPrivacyOptionsRequired {
                            SettingsRow(
                                icon: "hand.raised.fill",
                                title: L("settings.privacy"),
                                subtitle: L("settings.privacy.subtitle"),
                                color: ModernDesign.Colors.secondary
                            ) {
                                if let vc = ConsentManager.topViewController() {
                                    ConsentManager.shared.presentPrivacyOptions(from: vc)
                                }
                            }
                        }
                    }
                    
                    // ✅ Bouton Nouveautés
                    SettingsRow(
                        icon: "sparkles",
                        title: L("settings.release_notes"),
                        subtitle: L("settings.release_notes.subtitle"),
                        color: ModernDesign.Colors.warning
                    ) {
                        ReleaseNotesManager.shared.forceShow()
                    }
               
                    
                    SettingsSection(title: L("help.section.title")) {
                        SettingsRow(
                            icon: "questionmark.circle.fill",
                            title: L("help.center.title"),
                            subtitle: L("help.center.subtitle"),
                            color: ModernDesign.Colors.primary
                        ) {
                            showingHelpCenter = true
                        }
                    }
                    
                }
                .padding(.horizontal, ModernDesign.Spacing.lg)

                Spacer(minLength: 100)
            }
        }
        
        .sheet(isPresented: $showingCloudSettings) {
            CloudKitSettingsView()
        }
        .sheet(isPresented: $showingBackgroundSettings) {
            BackgroundSettingsView()
        }
        .sheet(isPresented: $showingJMethodConfig) {
            ModernJMethodConfigView()
        }
        .sheet(isPresented: $showingCategoriesManager) {
            ModernCategoriesManagerView()
        }
        .sheet(isPresented: $showingLanguageSelector) {
            LanguageSelectorView()
        }
        .sheet(isPresented: $showingRemoveAds) {
            RemoveAdsView()
        }
        .sheet(isPresented: $showingThemeSelector) {
                    ThemeSelectorView()
                }
        .sheet(isPresented: $showingHelpCenter) {
            HelpCenterView()
        }
        .alert(L("alert.reset_data.title"), isPresented: $showingResetAlert) {
            Button(L("alert.reset"), role: .destructive) {
                revisionManager.resetAllData()
            }
            Button(L("alert.cancel"), role: .cancel) { }
        } message: {
            Text(L("alert.reset_data.message"))
        }
        .alert(L("reward.ad_not_ready.title"), isPresented: $showRewardAdNotReady) {
            Button(L("alert.ok"), role: .cancel) {}
        } message: {
            Text(L("reward.ad_not_ready.message"))
        }
    }

    private func categoryCountText(_ count: Int) -> String {
        if count <= 1 {
            return "\(count) " + L("categories.count.singular")
        } else {
            return "\(count) " + L("categories.count.plural")
        }
    }
    
    private func intervalCountText(_ count: Int) -> String {
        if count <= 1 {
            return "\(count) " + L("jmethod.interval.singular")
        } else {
            return "\(count) " + L("jmethod.interval.plural")
        }
    }
    
    private func currentLanguageDisplayName() -> String {
        return languageManager.currentLanguage.displayName
    }
}

struct SettingsSection<Content: View>: View {
    let title: String
    let content: Content
    
    init(title: String, @ViewBuilder content: () -> Content) {
        self.title = title
        self.content = content()
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: ModernDesign.Spacing.md) {
            Text(title)
                .font(.system(size: 20, weight: .bold))
                .foregroundColor(.primary)
                .padding(.horizontal, ModernDesign.Spacing.lg)
            
            ModernCard(padding: 0) {
                content
            }
        }
    }
}

struct SettingsRow: View {
    let icon: String
    let title: String
    let subtitle: String
    let badge: String?
    let color: Color
    let action: () -> Void
    
    init(icon: String, title: String, subtitle: String, badge: String? = nil, color: Color, action: @escaping () -> Void) {
        self.icon = icon
        self.title = title
        self.subtitle = subtitle
        self.badge = badge
        self.color = color
        self.action = action
    }
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: ModernDesign.Spacing.md) {
                ZStack {
                    Circle()
                        .fill(color.opacity(0.2))
                        .frame(width: 40, height: 40)
                    
                    Image(systemName: icon)
                        .font(.system(size: 18, weight: .medium))
                        .foregroundColor(color)
                }
                
                VStack(alignment: .leading, spacing: ModernDesign.Spacing.xs) {
                    Text(title)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(.primary)
                    
                    Text(subtitle)
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                if let badge = badge {
                    Text(badge)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(.secondary)
                        .padding(.horizontal, ModernDesign.Spacing.sm)
                        .padding(.vertical, ModernDesign.Spacing.xs)
                        .background(.quaternary, in: RoundedRectangle(cornerRadius: ModernDesign.CornerRadius.sm))
                }
                
                Image(systemName: "chevron.right")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(.secondary)
            }
            .padding(ModernDesign.Spacing.md)
        }
        .buttonStyle(PlainButtonStyle())
    }
}

// MARK: - Modal Views Implementation

struct ModernAddSubjectView: View {
    @EnvironmentObject var revisionManager: RevisionManager
    @Environment(\.presentationMode) var presentationMode
    
    @State private var name = ""
    @State private var selectedCategory = ""
    @State private var newCategory = ""
    @State private var showingNewCategoryField = false
    @State private var difficulty = 3
    @State private var duration = ""
    @State private var firstRevisionDate = Date()
    
    var availableCategories: [String] {
        revisionManager.getAllCategories()
    }
    
    var body: some View {
        NavigationView {
            ScrollView(.vertical) {
                VStack(spacing: ModernDesign.Spacing.lg) {
                    VStack(spacing: ModernDesign.Spacing.sm) {
                        ZStack {
                            Circle()
                                .fill(LinearGradient(colors: [ModernDesign.Colors.primary.opacity(0.2), ModernDesign.Colors.primary.opacity(0.1)], startPoint: .topLeading, endPoint: .bottomTrailing))
                                .frame(width: 80, height: 80)
                            
                            Image(systemName: "plus.circle.fill")
                                .font(.system(size: 40))
                                .foregroundColor(ModernDesign.Colors.primary)
                        }
                        
                        Text(L("subject.add.title"))
                            .font(.system(size: 24, weight: .bold, design: .rounded))
                        
                        Text(L("subject.add.subtitle"))
                            .font(.system(size: 16, weight: .medium))
                            .foregroundColor(.secondary)
                    }
                    .padding(.top, ModernDesign.Spacing.lg)
                    
                    VStack(spacing: ModernDesign.Spacing.md) {
                        ModernCard {
                            VStack(alignment: .leading, spacing: ModernDesign.Spacing.md) {
                                HStack {
                                    Image(systemName: "book.fill")
                                        .foregroundColor(ModernDesign.Colors.primary)
                                    Text(L("subject.general_info"))
                                        .font(.system(size: 16, weight: .semibold))
                                    Spacer()
                                }
                                
                                TextField(L("subject.name.placeholder"), text: $name)
                                    .textFieldStyle(.roundedBorder)
                                
                                VStack(alignment: .leading, spacing: ModernDesign.Spacing.sm) {
                                    HStack {
                                        Text(L("subject.category"))
                                            .font(.system(size: 14, weight: .medium))
                                        Spacer()
                                        Button(showingNewCategoryField ? L("alert.cancel") : L("subject.category.new")) {
                                            withAnimation(.spring()) {
                                                showingNewCategoryField.toggle()
                                                if !showingNewCategoryField {
                                                    newCategory = ""
                                                }
                                            }
                                        }
                                        .font(.system(size: 12, weight: .semibold))
                                        .foregroundColor(ModernDesign.Colors.primary)
                                    }
                                    
                                    if showingNewCategoryField {
                                        HStack {
                                            TextField(L("subject.category.new.placeholder"), text: $newCategory)
                                                .textFieldStyle(.roundedBorder)
                                            
                                            GradientButton(L("common.add")) {
                                                if !newCategory.isEmpty {
                                                    revisionManager.addCategory(newCategory)
                                                    selectedCategory = newCategory
                                                    newCategory = ""
                                                    withAnimation(.spring()) {
                                                        showingNewCategoryField = false
                                                    }
                                                }
                                            }
                                        }
                                    } else {
                                        Menu {
                                            ForEach(revisionManager.getAllCategoriesWithDisplayNames(), id: \.key) { item in
                                                Button(item.displayName) {
                                                    selectedCategory = item.key
                                                }
                                            }
                                        } label: {
                                            HStack {
                                                Text(selectedCategory.isEmpty ?
                                                     L("subject.category.select") :
                                                     CategoryManager.displayName(for: selectedCategory))
                                                    .foregroundColor(selectedCategory.isEmpty ? .secondary : .primary)
                                                Spacer()
                                                Image(systemName: "chevron.down")
                                                    .foregroundColor(.secondary)
                                            }
                                            .padding()
                                            .background(.quaternary, in: RoundedRectangle(cornerRadius: ModernDesign.CornerRadius.sm))
                                        }
                                    }
                                }
                            }
                        }
                        
                        ModernCard {
                            VStack(alignment: .leading, spacing: ModernDesign.Spacing.md) {
                                HStack {
                                    Image(systemName: "calendar")
                                        .foregroundColor(ModernDesign.Colors.warning)
                                    Text(L("subject.planning"))
                                        .font(.system(size: 16, weight: .semibold))
                                    Spacer()
                                }
                                
                                DatePicker(L("subject.first_revision"), selection: $firstRevisionDate, displayedComponents: .date)
                                    .datePickerStyle(.compact)
                            }
                        }
                        
                        ModernCard {
                            VStack(alignment: .leading, spacing: ModernDesign.Spacing.md) {
                                HStack {
                                    Image(systemName: "slider.horizontal.3")
                                        .foregroundColor(ModernDesign.Colors.secondary)
                                    Text(L("subject.details"))
                                        .font(.system(size: 16, weight: .semibold))
                                    Spacer()
                                }
                                
                                VStack(alignment: .leading, spacing: ModernDesign.Spacing.sm) {
                                    Text(L("subject.difficulty"))
                                        .font(.system(size: 14, weight: .medium))
                                    
                                    HStack {
                                        ForEach(1...5, id: \.self) { level in
                                            Button(action: {
                                                withAnimation(.spring()) {
                                                    difficulty = level
                                                }
                                            }) {
                                                Image(systemName: level <= difficulty ? "star.fill" : "star")
                                                    .foregroundColor(level <= difficulty ? ModernDesign.Colors.warning : .secondary)
                                                    .font(.system(size: 20))
                                                    .scaleEffect(level <= difficulty ? 1.1 : 1.0)
                                            }
                                        }
                                        
                                        Spacer()
                                        
                                        Text(difficultyText)
                                            .font(.system(size: 14, weight: .medium))
                                            .foregroundColor(.secondary)
                                    }
                                }
                                
                                TextField(L("subject.duration.placeholder"), text: $duration)
                                    .keyboardType(.numberPad)
                                    .textFieldStyle(.roundedBorder)
                            }
                        }
                        
                    }
                    .padding(.horizontal, ModernDesign.Spacing.lg)
                    .padding(.bottom, ModernDesign.Spacing.lg)
                }
            }
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle(L("subject.create"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L("alert.cancel")) {
                        presentationMode.wrappedValue.dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(L("common.save")) { save() }
                        .fontWeight(.semibold)
                        .disabled(!canSave)
                }
            }
        }
    }

    private var canSave: Bool {
        !name.isEmpty && !selectedCategory.isEmpty
    }

    private func save() {
        guard canSave else { return }

        let subject = Subject(
            name: name,
            category: selectedCategory.isEmpty ? CategoryManager.otherCategoryKey : selectedCategory,
            difficulty: difficulty,
            estimatedDuration: Int(duration) ?? 60,
            createdDate: Date(),
            firstRevisionDate: firstRevisionDate,
            isCompleted: false
        )
        revisionManager.addSubject(subject)
        presentationMode.wrappedValue.dismiss()
    }
    
    private var difficultyText: String {
        switch difficulty {
        case 1: return L("difficulty.very_easy")
        case 2: return L("difficulty.easy")
        case 3: return L("difficulty.medium")
        case 4: return L("difficulty.hard")
        case 5: return L("difficulty.very_hard")
        default: return ""
        }
    }
}

struct ModernEditSubjectView: View {
    @EnvironmentObject var revisionManager: RevisionManager
    @Environment(\.presentationMode) var presentationMode
    
    let subject: Subject
    
    @State private var name = ""
    @State private var selectedCategory = ""
    @State private var newCategory = ""
    @State private var showingNewCategoryField = false
    @State private var difficulty = 3
    @State private var duration = ""
    @State private var firstRevisionDate = Date()
    @State private var isCompleted = false
    @State private var showingDeleteAlert = false
    
    var body: some View {
        NavigationView {
            ScrollView(.vertical) {
                VStack(spacing: ModernDesign.Spacing.lg) {
                    VStack(spacing: ModernDesign.Spacing.sm) {
                        ZStack {
                            Circle()
                                .fill(LinearGradient(colors: [ModernDesign.Colors.accent.opacity(0.2), ModernDesign.Colors.accent.opacity(0.1)], startPoint: .topLeading, endPoint: .bottomTrailing))
                                .frame(width: 80, height: 80)
                            
                            Image(systemName: "pencil.circle.fill")
                                .font(.system(size: 40))
                                .foregroundColor(ModernDesign.Colors.accent)
                        }
                        
                        Text(L("subject.edit.title"))
                            .font(.system(size: 24, weight: .bold, design: .rounded))
                        
                        Text(L("subject.edit.subtitle"))
                            .font(.system(size: 16, weight: .medium))
                            .foregroundColor(.secondary)
                    }
                    .padding(.top, ModernDesign.Spacing.lg)
                    
                    VStack(spacing: ModernDesign.Spacing.md) {
                        ModernCard {
                            VStack(alignment: .leading, spacing: ModernDesign.Spacing.md) {
                                HStack {
                                    Image(systemName: "book.fill")
                                        .foregroundColor(ModernDesign.Colors.primary)
                                    Text(L("subject.general_info"))
                                        .font(.system(size: 16, weight: .semibold))
                                    Spacer()
                                }
                                
                                TextField(L("subject.name.placeholder"), text: $name)
                                    .textFieldStyle(.roundedBorder)
                                
                                VStack(alignment: .leading, spacing: ModernDesign.Spacing.sm) {
                                    HStack {
                                        Text(L("subject.category"))
                                            .font(.system(size: 14, weight: .medium))
                                        Spacer()
                                        Button(showingNewCategoryField ? L("alert.cancel") : L("subject.category.new")) {
                                            withAnimation(.spring()) {
                                                showingNewCategoryField.toggle()
                                                if !showingNewCategoryField {
                                                    newCategory = ""
                                                }
                                            }
                                        }
                                        .font(.system(size: 12, weight: .semibold))
                                        .foregroundColor(ModernDesign.Colors.primary)
                                    }
                                    
                                    if showingNewCategoryField {
                                        HStack {
                                            TextField(L("subject.category.new.placeholder"), text: $newCategory)
                                                .textFieldStyle(.roundedBorder)
                                            
                                            GradientButton(L("common.add")) {
                                                if !newCategory.isEmpty {
                                                    revisionManager.addCategory(newCategory)
                                                    selectedCategory = newCategory
                                                    newCategory = ""
                                                    withAnimation(.spring()) {
                                                        showingNewCategoryField = false
                                                    }
                                                }
                                            }
                                        }
                                    } else {
                                        Menu {
                                            ForEach(revisionManager.getAllCategoriesWithDisplayNames(), id: \.key) { item in
                                                Button(item.displayName) {
                                                    selectedCategory = item.key
                                                }
                                            }
                                        } label: {
                                            HStack {
                                                Text(CategoryManager.displayName(for: selectedCategory))
                                                    .foregroundColor(.primary)
                                                Spacer()
                                                Image(systemName: "chevron.down")
                                                    .foregroundColor(.secondary)
                                            }
                                            .padding()
                                            .background(.quaternary, in: RoundedRectangle(cornerRadius: ModernDesign.CornerRadius.sm))
                                        }
                                    }
                                }
                            }
                        }
                        
                        ModernCard {
                            VStack(alignment: .leading, spacing: ModernDesign.Spacing.md) {
                                HStack {
                                    Image(systemName: "calendar")
                                        .foregroundColor(ModernDesign.Colors.warning)
                                    Text(L("subject.planning") + " " + L("common.and") + " " + L("subject.status"))
                                        .font(.system(size: 16, weight: .semibold))
                                    Spacer()
                                }
                                
                                DatePicker(L("subject.first_revision"), selection: $firstRevisionDate, displayedComponents: .date)
                                    .datePickerStyle(.compact)
                                
                                Toggle(isOn: $isCompleted) {
                                    HStack {
                                        Image(systemName: isCompleted ? "checkmark.circle.fill" : "circle")
                                            .foregroundColor(isCompleted ? ModernDesign.Colors.success : .secondary)
                                        Text(L("subject.completed"))
                                            .font(.system(size: 16, weight: .medium))
                                    }
                                }
                                .toggleStyle(SwitchToggleStyle())
                            }
                        }
                        
                        ModernCard {
                            VStack(alignment: .leading, spacing: ModernDesign.Spacing.md) {
                                HStack {
                                    Image(systemName: "slider.horizontal.3")
                                        .foregroundColor(ModernDesign.Colors.secondary)
                                    Text(L("subject.details"))
                                        .font(.system(size: 16, weight: .semibold))
                                    Spacer()
                                }
                                
                                VStack(alignment: .leading, spacing: ModernDesign.Spacing.sm) {
                                    Text(L("subject.difficulty"))
                                        .font(.system(size: 14, weight: .medium))
                                    
                                    HStack {
                                        ForEach(1...5, id: \.self) { level in
                                            Button(action: {
                                                withAnimation(.spring()) {
                                                    difficulty = level
                                                }
                                            }) {
                                                Image(systemName: level <= difficulty ? "star.fill" : "star")
                                                    .foregroundColor(level <= difficulty ? ModernDesign.Colors.warning : .secondary)
                                                    .font(.system(size: 20))
                                                    .scaleEffect(level <= difficulty ? 1.1 : 1.0)
                                            }
                                        }
                                        
                                        Spacer()
                                        
                                        Text(difficultyText)
                                            .font(.system(size: 14, weight: .medium))
                                            .foregroundColor(.secondary)
                                    }
                                }
                                
                                TextField(L("subject.duration.placeholder"), text: $duration)
                                    .keyboardType(.numberPad)
                                    .textFieldStyle(.roundedBorder)
                            }
                        }
                        
                        ModernCard {
                            VStack(alignment: .leading, spacing: ModernDesign.Spacing.md) {
                                HStack {
                                    Image(systemName: "exclamationmark.triangle.fill")
                                        .foregroundColor(ModernDesign.Colors.danger)
                                    Text(L("subject.danger_zone"))
                                        .font(.system(size: 16, weight: .semibold))
                                    Spacer()
                                }
                                
                                Button(L("subject.delete")) {
                                    showingDeleteAlert = true
                                }
                                .foregroundColor(ModernDesign.Colors.danger)
                                .font(.system(size: 16, weight: .semibold))
                            }
                        }
                        
                    }
                    .padding(.horizontal, ModernDesign.Spacing.lg)
                    .padding(.bottom, ModernDesign.Spacing.lg)
                }
            }
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle(L("common.edit"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L("alert.cancel")) {
                        presentationMode.wrappedValue.dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(L("common.save")) { save() }
                        .fontWeight(.semibold)
                        .disabled(!canSave)
                }
            }
        }
        .onAppear {
            LanguageManager.shared.debugAvailableBundles()
        }
        .onAppear {
            name = subject.name
            selectedCategory = CategoryManager.keyForDisplayName(subject.category)
            difficulty = subject.difficulty
            duration = String(subject.estimatedDuration)
            firstRevisionDate = subject.firstRevisionDate
            isCompleted = subject.isCompleted
        }
        .alert(L("alert.delete_subject.title"), isPresented: $showingDeleteAlert) {
            Button(L("alert.delete"), role: .destructive) {
                revisionManager.deleteSubject(subject)
                presentationMode.wrappedValue.dismiss()
            }
            Button(L("alert.cancel"), role: .cancel) { }
        } message: {
            Text(L("alert.delete_subject.message"))
        }
    }
    
    private var canSave: Bool {
        !name.isEmpty && !selectedCategory.isEmpty
    }

    private func save() {
        guard canSave else { return }

        let updatedSubject = Subject(
            id: subject.id,
            name: name,
            category: selectedCategory,
            difficulty: difficulty,
            estimatedDuration: Int(duration) ?? subject.estimatedDuration,
            createdDate: subject.createdDate,
            firstRevisionDate: firstRevisionDate,
            isCompleted: isCompleted,
            completionDate: isCompleted ? (subject.completionDate ?? Date()) : nil
        )

        revisionManager.updateSubject(updatedSubject)
        presentationMode.wrappedValue.dismiss()
    }

    private var difficultyText: String {
        switch difficulty {
        case 1: return L("difficulty.very_easy")
        case 2: return L("difficulty.easy")
        case 3: return L("difficulty.medium")
        case 4: return L("difficulty.hard")
        case 5: return L("difficulty.very_hard")
        default: return ""
        }
    }
}

struct ModernCategoriesManagerView: View {
    @EnvironmentObject var revisionManager: RevisionManager
    @Environment(\.presentationMode) var presentationMode
    @State private var newCategoryName = ""
    @State private var editingCategory: String? = nil
    @State private var editingName = ""
    
    var body: some View {
        NavigationView {
            ScrollView(.vertical) {
                VStack(spacing: ModernDesign.Spacing.lg) {
                    VStack(spacing: ModernDesign.Spacing.sm) {
                        ZStack {
                            Circle()
                                .fill(LinearGradient(colors: [ModernDesign.Colors.primary.opacity(0.2), ModernDesign.Colors.primary.opacity(0.1)], startPoint: .topLeading, endPoint: .bottomTrailing))
                                .frame(width: 80, height: 80)
                            
                            Image(systemName: "folder.fill")
                                .font(.system(size: 40))
                                .foregroundColor(ModernDesign.Colors.primary)
                        }
                        
                        Text(L("categories.title"))
                            .font(.system(size: 24, weight: .bold, design: .rounded))
                        
                        Text(L("categories.subtitle"))
                            .font(.system(size: 16, weight: .medium))
                            .foregroundColor(.secondary)
                    }
                    .padding(.top, ModernDesign.Spacing.lg)
                    
                    VStack(spacing: ModernDesign.Spacing.md) {
                        ModernCard {
                            VStack(alignment: .leading, spacing: ModernDesign.Spacing.md) {
                                HStack {
                                    Image(systemName: "plus.circle.fill")
                                        .foregroundColor(ModernDesign.Colors.success)
                                    Text(L("categories.add"))
                                        .font(.system(size: 16, weight: .semibold))
                                    Spacer()
                                }
                                
                                HStack {
                                    TextField(L("categories.add.placeholder"), text: $newCategoryName)
                                        .textFieldStyle(.roundedBorder)
                                    
                                    GradientButton(L("common.add")) {
                                        if !newCategoryName.trimmingCharacters(in: .whitespaces).isEmpty {
                                            revisionManager.addCategory(newCategoryName.trimmingCharacters(in: .whitespaces))
                                            newCategoryName = ""
                                        }
                                    }
                                }
                            }
                        }
                        
                        if !revisionManager.defaultCategories.isEmpty {
                            VStack(alignment: .leading, spacing: ModernDesign.Spacing.sm) {
                                Text(L("categories.default"))
                                    .font(.system(size: 18, weight: .bold))
                                    .foregroundColor(.primary)
                                    .padding(.horizontal, ModernDesign.Spacing.lg)
                                
                                ModernCard(padding: 0) {
                                    VStack(spacing: 1) {
                                        ForEach(revisionManager.defaultCategories, id: \.self) { categoryKey in
                                            HStack {
                                                Image(systemName: "folder")
                                                    .foregroundColor(.secondary)
                                                    .frame(width: 20)
                                                
                                                Text(CategoryManager.displayName(for: categoryKey))
                                                    .font(.system(size: 16, weight: .medium))
                                                    .foregroundColor(.secondary)
                                                
                                                Spacer()
                                                
                                                Text(L("categories.default_badge"))
                                                    .font(.system(size: 12, weight: .medium))
                                                    .foregroundColor(.secondary)
                                                    .padding(.horizontal, ModernDesign.Spacing.sm)
                                                    .padding(.vertical, ModernDesign.Spacing.xs)
                                                    .background(.quaternary, in: RoundedRectangle(cornerRadius: ModernDesign.CornerRadius.sm))
                                            }
                                            .padding(ModernDesign.Spacing.md)
                                            .background(Color(.systemBackground))
                                        }
                                    }
                                }
                            }
                        }
                        
                        if !revisionManager.customCategories.isEmpty {
                            VStack(alignment: .leading, spacing: ModernDesign.Spacing.sm) {
                                Text(L("categories.custom"))
                                    .font(.system(size: 18, weight: .bold))
                                    .foregroundColor(.primary)
                                    .padding(.horizontal, ModernDesign.Spacing.lg)
                                
                                ModernCard(padding: 0) {
                                    VStack(spacing: 1) {
                                        ForEach(revisionManager.customCategories, id: \.self) { categoryKey in
                                            HStack {
                                                Image(systemName: "folder.fill")
                                                    .foregroundColor(ModernDesign.Colors.primary)
                                                    .frame(width: 20)
                                                
                                                if editingCategory == categoryKey {
                                                    HStack {
                                                        TextField(L("categories.edit.placeholder"), text: $editingName)
                                                            .textFieldStyle(.roundedBorder)
                                                        
                                                        Button(L("categories.save")) {
                                                            if !editingName.trimmingCharacters(in: .whitespaces).isEmpty {
                                                                revisionManager.updateCategory(from: categoryKey, to: editingName.trimmingCharacters(in: .whitespaces))
                                                                editingCategory = nil
                                                                editingName = ""
                                                            }
                                                        }
                                                        .font(.system(size: 12, weight: .semibold))
                                                        .foregroundColor(ModernDesign.Colors.success)
                                                        
                                                        Button(L("alert.cancel")) {
                                                            editingCategory = nil
                                                            editingName = ""
                                                        }
                                                        .font(.system(size: 12, weight: .semibold))
                                                        .foregroundColor(.secondary)
                                                    }
                                                } else {
                                                    Text(categoryKey)
                                                        .font(.system(size: 16, weight: .medium))
                                                        .foregroundColor(.primary)
                                                    
                                                    Spacer()
                                                    
                                                    HStack(spacing: ModernDesign.Spacing.md) {
                                                        Button(L("categories.edit")) {
                                                            editingCategory = categoryKey
                                                            editingName = categoryKey
                                                        }
                                                        .font(.system(size: 12, weight: .semibold))
                                                        .foregroundColor(ModernDesign.Colors.warning)
                                                        
                                                        Button(L("categories.delete")) {
                                                            revisionManager.deleteCategory(categoryKey)
                                                        }
                                                        .font(.system(size: 12, weight: .semibold))
                                                        .foregroundColor(ModernDesign.Colors.danger)
                                                    }
                                                }
                                            }
                                            .padding(ModernDesign.Spacing.md)
                                            .background(Color(.systemBackground))
                                        }
                                    }
                                }
                            }
                        }
                        
                    }
                    .padding(.horizontal, ModernDesign.Spacing.lg)
                    .padding(.bottom, ModernDesign.Spacing.lg)
                }
            }
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle(L("categories.title"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(L("alert.close")) {
                        presentationMode.wrappedValue.dismiss()
                    }
                    .fontWeight(.semibold)
                }
            }
        }
    }
}

struct ModernJMethodConfigView: View {
    @EnvironmentObject var revisionManager: RevisionManager
    @Environment(\.presentationMode) var presentationMode
    @State private var intervals: [Int] = []
    @State private var newInterval = ""
    @State private var showingAlert = false
    @State private var alertMessage = ""
    
    var body: some View {
        NavigationStack {
        VStack(spacing: 20) {
            Text(L("jmethod.title"))
                .font(.title)
                .fontWeight(.bold)
                .padding(.top)
            
            Text(L("jmethod.subtitle"))
                .foregroundColor(.secondary)
            
            HStack {
                TextField(L("jmethod.days_placeholder"), text: $newInterval)
                    .keyboardType(.numberPad)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                
                Button(L("jmethod.add_interval")) {
                    addInterval()
                }
                .disabled(newInterval.isEmpty)
            }
            .padding(.horizontal)
            
            if !intervals.isEmpty {
                Text(L("jmethod.current"))
                    .font(.headline)
                
                ForEach(intervals.indices, id: \.self) { index in
                    HStack {
                        Text("J+\(intervals[index])")
                            .fontWeight(.bold)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Color.blue)
                            .foregroundColor(.white)
                            .cornerRadius(8)
                        
                        Text(intervalDescriptionText(for: intervals[index]))
                        
                        Spacer()
                        
                        Button(L("jmethod.remove")) {
                            intervals.remove(at: index)
                        }
                        .foregroundColor(.red)
                    }
                    .padding(.horizontal)
                }
            }
            
            Text(L("jmethod.presets"))
                .font(.headline)
                .padding(.top)
            
            VStack(spacing: 10) {
                Button(L("jmethod.classic")) {
                    intervals = [1, 7, 30, 90, 365]
                }
                .padding()
                .frame(maxWidth: .infinity)
                .background(Color.gray.opacity(0.2))
                .cornerRadius(8)
                
                Button(L("jmethod.close")) {
                    intervals = [1, 3, 7, 14, 30, 60]
                }
                .padding()
                .frame(maxWidth: .infinity)
                .background(Color.gray.opacity(0.2))
                .cornerRadius(8)
                
                Button(L("jmethod.simple")) {
                    intervals = [1, 7, 30]
                }
                .padding()
                .frame(maxWidth: .infinity)
                .background(Color.gray.opacity(0.2))
                .cornerRadius(8)
                
                Button(L("jmethod.intensive")) {
                    intervals = [1, 2, 4, 7, 14, 21, 30]
                }
                .padding()
                .frame(maxWidth: .infinity)
                .background(Color.gray.opacity(0.2))
                .cornerRadius(8)
            }
            .padding(.horizontal)
            
            Spacer()
        }
        .scrollDismissesKeyboard(.interactively)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button(L("alert.cancel")) {
                    presentationMode.wrappedValue.dismiss()
                }
            }
            ToolbarItem(placement: .confirmationAction) {
                Button(L("common.save")) { saveIntervals() }
                    .fontWeight(.semibold)
                    .disabled(intervals.isEmpty)
            }
        }
        }
        .onAppear {
            intervals = revisionManager.jMethodIntervals
        }
        .alert(L("jmethod.configuration"), isPresented: $showingAlert) {
            Button(L("alert.ok")) {
                if alertMessage.contains(L("jmethod.saved_success")) {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                        presentationMode.wrappedValue.dismiss()
                    }
                }
            }
        } message: {
            Text(alertMessage)
        }
    }

    // Fonction utilitaire pour les descriptions d'intervalles avec pluriels
    private func intervalDescriptionText(for days: Int) -> String {
        if days == 1 {
            return String(format: L("time.after_days"), days)
        } else {
            return String(format: L("time.after_days_plural"), days)
        }
    }

    private func addInterval() {
        guard let interval = Int(newInterval), interval > 0 else {
            alertMessage = L("jmethod.error.invalid_number")
            showingAlert = true
            return
        }
        
        if intervals.contains(interval) {
            alertMessage = L("jmethod.error.already_exists")
            showingAlert = true
            return
        }
        
        intervals.append(interval)
        intervals.sort()
        newInterval = ""
    }

    private func saveIntervals() {
        revisionManager.updateJMethodIntervals(intervals)
        alertMessage = L("jmethod.saved_success")
        showingAlert = true
    }
}
