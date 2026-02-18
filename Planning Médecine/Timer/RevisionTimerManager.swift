//
//  RevisionTimerManager.swift
//  Planning Médecine
//
//  Created by Maurice AZRAK on 26/11/2025.
//


import Foundation
import Combine
import AVFoundation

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
        return durations[category] ?? 25 // Par défaut 25 minutes (Pomodoro)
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
            let category = subject.category ?? "Autre"
            let minutes = getCustomDuration(for: category)
            totalTime = TimeInterval(minutes * 60)
        }
        
        timeRemaining = totalTime
        startDate = Date()
        isRunning = true
        isPaused = false
        
        startTimerLoop()
        
        print("⏱️ Timer démarré pour \(subject.nom ?? "Unknown"): \(Int(totalTime/60)) minutes")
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
    
    /// Ajouter du temps (en minutes)
    func addTime(_ minutes: Int) {
        guard isRunning else { return }
        
        let additionalTime = TimeInterval(minutes * 60)
        totalTime += additionalTime
        timeRemaining += additionalTime
        
        print("➕ +\(minutes) minutes ajoutées")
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
        stopTimer()
        playCompletionSound()
        
        // Envoyer une notification
        NotificationCenter.default.post(name: .timerCompleted, object: currentSubject)
        
        print("✅ Timer terminé!")
    }
    
    // MARK: - Son de Fin
    
    private func playCompletionSound() {
        // Vibration
        let generator = UINotificationFeedbackGenerator()
        generator.notificationOccurred(.success)
        
        // Son système
        AudioServicesPlaySystemSound(1057) // Anticipate sound
        
        // Son personnalisé (optionnel)
        // Ajoute un fichier "timer_complete.mp3" dans ton projet
        if let soundURL = Bundle.main.url(forResource: "timer_complete", withExtension: "mp3") {
            do {
                audioPlayer = try AVAudioPlayer(contentsOf: soundURL)
                audioPlayer?.play()
            } catch {
                print("❌ Erreur lecture son: \(error)")
            }
        }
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
}