import Foundation
import Combine
import AVFoundation
#if canImport(UIKit)
import UIKit
#endif

/// Gestionnaire de timer de révision avec personnalisation par matière
class RevisionTimerManager: ObservableObject {
    static let shared = RevisionTimerManager()
    
    // État du timer
    @Published var isRunning = false
    @Published var isPaused = false
    @Published var timeRemaining: TimeInterval = 0
    @Published var totalTime: TimeInterval = 0
    @Published var currentSubject: Subject?
    @Published var progress: Double = 0
    
    // MARK: - Mode Pomodoro
    @Published var isPomodoroMode: Bool = false
    @Published var pomodoroPhase: PomodoroPhase = .work
    @Published var pomodoroCurrentCycle: Int = 0
    @Published var pomodoroTotalCycles: Int = 4

    // Durées Pomodoro (en minutes)
    var pomodoroDurations = PomodoroDurations()

    enum PomodoroPhase {
        case work
        case shortBreak
        case longBreak

        func label() -> String {
            switch self {
            case .work:       return L("pomodoro.phase.work")
            case .shortBreak: return L("pomodoro.phase.short_break")
            case .longBreak:  return L("pomodoro.phase.long_break")
            }
        }

        var icon: String {
            switch self {
            case .work:       return "brain.head.profile"
            case .shortBreak: return "cup.and.saucer.fill"
            case .longBreak:  return "figure.walk"
            }
        }
    }

    struct PomodoroDurations {
        var work: Int       = 25   // minutes
        var shortBreak: Int = 5
        var longBreak: Int  = 15
        var cyclesBeforeLongBreak: Int = 4
    }
    
    private var timer: Timer?
    private var startDate: Date?
    private var pauseDate: Date?
    private var audioPlayer: AVAudioPlayer?
    
    // Clé UserDefaults pour les durées personnalisées
    private let timerDurationsKey = "customTimerDurations"
    
    private init() {
        setupAudioSession()
    }
    
    // MARK: - Configuration Audio
    
    private func setupAudioSession() {
        do {
            try AVAudioSession.sharedInstance().setCategory(.playback, mode: .default)
            try AVAudioSession.sharedInstance().setActive(true)
        } catch {
            print("❌ Erreur configuration audio: \(error)")
        }
    }
    
    // MARK: - Gestion des Durées Personnalisées
    
    /// Obtenir la durée personnalisée pour une matière (en minutes)
    func getCustomDuration(for category: String) -> Int {
        let durations = UserDefaults.standard.dictionary(forKey: timerDurationsKey) as? [String: Int] ?? [:]
        return durations[category] ?? 45 // Par défaut 45 minutes
    }
    
    /// Définir une durée personnalisée pour une matière (en minutes)
    func setCustomDuration(_ minutes: Int, for category: String) {
        var durations = UserDefaults.standard.dictionary(forKey: timerDurationsKey) as? [String: Int] ?? [:]
        durations[category] = minutes
        UserDefaults.standard.set(durations, forKey: timerDurationsKey)
        print("✅ Durée timer pour \(category): \(minutes) minutes")
    }
    
    /// Obtenir toutes les durées personnalisées
    func getAllCustomDurations() -> [String: Int] {
        return UserDefaults.standard.dictionary(forKey: timerDurationsKey) as? [String: Int] ?? [:]
    }
    
    // MARK: - Contrôle du Timer
    
    /// Démarrer un timer pour une matière
    func startTimer(for subject: Subject, duration: TimeInterval? = nil) {
        stopTimer() // Arrêter tout timer en cours
        
        currentSubject = subject
        
        // Utiliser la durée personnalisée ou celle fournie
        if let duration = duration {
            totalTime = duration
        } else {
            let category = subject.category
            let minutes = getCustomDuration(for: category)
            totalTime = TimeInterval(minutes * 60)
        }
        
        timeRemaining = totalTime
        startDate = Date()
        isRunning = true
        isPaused = false
        
        startTimerLoop()
        
        print("⏱️ Timer démarré pour \(subject.name): \(Int(totalTime/60)) minutes")
    }
    
    /// Démarrer un timer personnalisé (sans matière)
    func startCustomTimer(duration: TimeInterval) {
        stopTimer()
        
        currentSubject = nil
        totalTime = duration
        timeRemaining = totalTime
        startDate = Date()
        isRunning = true
        isPaused = false
        
        startTimerLoop()
        
        print("⏱️ Timer personnalisé démarré: \(Int(duration/60)) minutes")
    }
    
    /// Mettre en pause
    func pauseTimer() {
        guard isRunning, !isPaused else { return }
        
        isPaused = true
        pauseDate = Date()
        timer?.invalidate()
        timer = nil
        
        print("⏸️ Timer mis en pause")
    }
    
    /// Reprendre
    func resumeTimer() {
        guard isRunning, isPaused else { return }
        
        isPaused = false
        
        // Ajuster la date de début en fonction du temps de pause
        if let pauseDate = pauseDate, let startDate = startDate {
            let pauseDuration = Date().timeIntervalSince(pauseDate)
            self.startDate = startDate.addingTimeInterval(pauseDuration)
        }
        
        startTimerLoop()
        
        print("▶️ Timer repris")
    }
    
    /// Arrêter
    func stopTimer() {
        timer?.invalidate()
        timer = nil
        isRunning = false
        isPaused = false
        timeRemaining = 0
        totalTime = 0
        progress = 0
        currentSubject = nil
        startDate = nil
        pauseDate = nil
        
        print("⏹️ Timer arrêté")
    }
    
    // ✅ NOUVELLE FONCTION : Ajouter du temps (en minutes)
    func addTime(_ minutes: Int) {
        guard isRunning else { return }
        
        let additionalTime = TimeInterval(minutes * 60)
        totalTime += additionalTime
        timeRemaining += additionalTime
        
        print("➕ +\(minutes) minutes ajoutées")
    }
    
    // ✅ NOUVELLE FONCTION : Retirer du temps (en minutes)
    func removeTime(_ minutes: Int) {
        guard isRunning else { return }
        
        let timeToRemove = TimeInterval(minutes * 60)
        
        // Ne pas descendre en dessous de 1 minute restante
        let minTimeRemaining: TimeInterval = 60 // 1 minute
        
        if timeRemaining - timeToRemove < minTimeRemaining {
            // Si on retire trop, on met juste à 1 minute
            let actualRemoved = timeRemaining - minTimeRemaining
            totalTime -= actualRemoved
            timeRemaining = minTimeRemaining
            print("⚠️ Temps minimum atteint (1 minute)")
        } else {
            totalTime -= timeToRemove
            timeRemaining -= timeToRemove
            print("➖ -\(minutes) minutes retirées")
        }
        
        // Recalculer le progress
        if let startDate = startDate {
            let elapsed = Date().timeIntervalSince(startDate)
            progress = totalTime > 0 ? min(1.0, elapsed / totalTime) : 0
        }
    }
    
    // MARK: - Logique du Timer
    
    private func startTimerLoop() {
        timer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
            self?.updateTimer()
        }
    }
    
    private func updateTimer() {
        guard let startDate = startDate else { return }
        
        let elapsed = Date().timeIntervalSince(startDate)
        timeRemaining = max(0, totalTime - elapsed)
        progress = totalTime > 0 ? min(1.0, elapsed / totalTime) : 0
        
        // Timer terminé
        if timeRemaining <= 0 {
            timerCompleted()
        }
    }
    
    private func timerCompleted() {
        timer?.invalidate()
        timer = nil
        isRunning = false
        isPaused = false
        timeRemaining = 0
        progress = 1.0

        playCompletionSound()

        if isPomodoroMode {
            // En mode Pomodoro : notifier la vue pour afficher l'alerte de transition
            NotificationCenter.default.post(name: .pomodoroPhaseCompleted, object: pomodoroPhase)
            print("🍅 Phase Pomodoro terminée: \(pomodoroPhase.label())")
        } else {
            NotificationCenter.default.post(name: .timerCompleted, object: currentSubject)
            print("✅ Timer terminé!")
        }
    }
    
    // MARK: - Mode Pomodoro

    /// Démarre le mode Pomodoro (réinitialise les cycles)
    func startPomodoro(for subject: Subject? = nil) {
        stopTimer()
        isPomodoroMode = true
        pomodoroPhase = .work
        pomodoroCurrentCycle = 0
        currentSubject = subject

        let duration = TimeInterval(pomodoroDurations.work * 60)
        totalTime = duration
        timeRemaining = duration
        startDate = Date()
        isRunning = true
        isPaused = false

        startTimerLoop()
        print("🍅 Pomodoro démarré — Cycle 1/\(pomodoroDurations.cyclesBeforeLongBreak) — Travail")
    }

    /// Passe à la phase suivante du Pomodoro
    func advancePomodoroPhase() {
        guard isPomodoroMode else { return }

        switch pomodoroPhase {
        case .work:
            pomodoroCurrentCycle += 1
            if pomodoroCurrentCycle >= pomodoroDurations.cyclesBeforeLongBreak {
                pomodoroPhase = .longBreak
                totalTime = TimeInterval(pomodoroDurations.longBreak * 60)
                print("🍅 Longue pause après \(pomodoroCurrentCycle) cycles")
            } else {
                pomodoroPhase = .shortBreak
                totalTime = TimeInterval(pomodoroDurations.shortBreak * 60)
                print("🍅 Courte pause — Cycle \(pomodoroCurrentCycle)/\(pomodoroDurations.cyclesBeforeLongBreak)")
            }

        case .shortBreak:
            pomodoroPhase = .work
            totalTime = TimeInterval(pomodoroDurations.work * 60)
            print("🍅 Reprise travail — Cycle \(pomodoroCurrentCycle + 1)/\(pomodoroDurations.cyclesBeforeLongBreak)")

        case .longBreak:
            // Série complète terminée
            pomodoroCurrentCycle = 0
            pomodoroPhase = .work
            totalTime = TimeInterval(pomodoroDurations.work * 60)
            print("🍅 Nouvelle série Pomodoro")
        }

        timeRemaining = totalTime
        startDate = Date()
        progress = 0
        isPaused = false
        startTimerLoop()
    }

    /// Arrêter le Pomodoro et réinitialiser
    func stopPomodoro() {
        stopTimer()
        isPomodoroMode = false
        pomodoroPhase = .work
        pomodoroCurrentCycle = 0
    }
    
    // MARK: - Son de Fin
    
    private func playCompletionSound() {
        #if canImport(UIKit)
        // Vibration (seulement sur iOS)
        let generator = UINotificationFeedbackGenerator()
        generator.notificationOccurred(.success)
        
        // ✅ Son système "Tilt" (ID: 1057)
        AudioServicesPlaySystemSound(1057)
        #endif
    }
    
    // MARK: - Helpers
    
    /// Formater le temps restant (MM:SS)
    func formattedTimeRemaining() -> String {
        let minutes = Int(timeRemaining) / 60
        let seconds = Int(timeRemaining) % 60
        return String(format: "%02d:%02d", minutes, seconds)
    }
    
    /// Obtenir le pourcentage de progression
    func progressPercentage() -> Int {
        return Int(progress * 100)
    }
}

// MARK: - Notification

extension Notification.Name {
    static let timerCompleted = Notification.Name("timerCompleted")
    static let pomodoroPhaseCompleted = Notification.Name("pomodoroPhaseCompleted")

}
