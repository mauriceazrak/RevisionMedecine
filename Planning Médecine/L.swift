//
//  Strings.swift
//  Planning Médecine
//
//  Génération des clés de localisation typées
//

import Foundation

enum L {
    
    // MARK: - Today View
    enum Today {
        static let title = NSLocalizedString("today.title", comment: "")
        static let subtitle = NSLocalizedString("today.subtitle", comment: "")
        static let noSessions = NSLocalizedString("today.no_sessions", comment: "")
        static let noSessionsSubtitle = NSLocalizedString("today.no_sessions.subtitle", comment: "")
        static let reviseButton = NSLocalizedString("today.revise_button", comment: "")
        static let allDone = NSLocalizedString("today.all_done", comment: "")
        static let allDoneMessage = NSLocalizedString("today.all_done.message", comment: "")
    }
    
    // MARK: - Planning View
    enum Planning {
        static let title = NSLocalizedString("planning.title", comment: "")
        static let subtitle = NSLocalizedString("planning.subtitle", comment: "")
        static let noSessions = NSLocalizedString("planning.no_sessions", comment: "")
        static let noSessionsSubtitle = NSLocalizedString("planning.no_sessions.subtitle", comment: "")
    }
    
    // MARK: - Subjects View
    enum Subjects {
        static let title = NSLocalizedString("subjects.title", comment: "")
        static let addButton = NSLocalizedString("subjects.add_button", comment: "")
        static let noSubjects = NSLocalizedString("subjects.no_subjects", comment: "")
        static let delete = NSLocalizedString("subjects.delete", comment: "")
    }
    
    // MARK: - Subject Detail
    enum SubjectDetail {
        static let category = NSLocalizedString("subject.category", comment: "")
        static let difficulty = NSLocalizedString("subject.difficulty", comment: "")
        static let duration = NSLocalizedString("subject.duration", comment: "")
        static let firstRevision = NSLocalizedString("subject.first_revision", comment: "")
        static let progress = NSLocalizedString("subject.progress", comment: "")
        static let completed = NSLocalizedString("subject.completed", comment: "")
        static let notStarted = NSLocalizedString("subject.not_started", comment: "")
    }
    
    // MARK: - Add/Edit Subject
    enum SubjectForm {
        static let addTitle = NSLocalizedString("subject.add.title", comment: "")
        static let editTitle = NSLocalizedString("subject.edit.title", comment: "")
        static let namePlaceholder = NSLocalizedString("subject.name.placeholder", comment: "")
        static let selectCategory = NSLocalizedString("subject.select_category", comment: "")
        static let selectDifficulty = NSLocalizedString("subject.select_difficulty", comment: "")
        static let estimatedDuration = NSLocalizedString("subject.estimated_duration", comment: "")
    }
    
    // MARK: - Completion View
    enum Completion {
        static let title = NSLocalizedString("completion.title", comment: "")
        static let subtitle = NSLocalizedString("completion.subtitle", comment: "")
        static let duration = NSLocalizedString("completion.duration", comment: "")
        static let durationPlaceholder = NSLocalizedString("completion.duration.placeholder", comment: "")
        static let confidence = NSLocalizedString("completion.confidence", comment: "")
        static let notes = NSLocalizedString("completion.notes", comment: "")
        static let notesPlaceholder = NSLocalizedString("completion.notes.placeholder", comment: "")
        static let complete = NSLocalizedString("completion.complete", comment: "")
    }
    
    // MARK: - Confidence Levels
    enum Confidence {
        static let veryLow = NSLocalizedString("confidence.very_low", comment: "")
        static let low = NSLocalizedString("confidence.low", comment: "")
        static let medium = NSLocalizedString("confidence.medium", comment: "")
        static let good = NSLocalizedString("confidence.good", comment: "")
        static let excellent = NSLocalizedString("confidence.excellent", comment: "")
    }
    
    // MARK: - Settings View
    enum Settings {
        static let title = NSLocalizedString("settings.title", comment: "")
        static let language = NSLocalizedString("settings.language", comment: "")
        static let notifications = NSLocalizedString("settings.notifications", comment: "")
        static let about = NSLocalizedString("settings.about", comment: "")
        static let version = NSLocalizedString("settings.version", comment: "")
        static let privacyPolicy = NSLocalizedString("settings.privacy_policy", comment: "")
        static let support = NSLocalizedString("settings.support", comment: "")
    }
    
    // MARK: - Stats View
    enum Stats {
        static let title = NSLocalizedString("stats.title", comment: "")
        static let totalSessions = NSLocalizedString("stats.total_sessions", comment: "")
        static let completedSessions = NSLocalizedString("stats.completed_sessions", comment: "")
        static let averageConfidence = NSLocalizedString("stats.average_confidence", comment: "")
        static let totalTime = NSLocalizedString("stats.total_time", comment: "")
        static let streak = NSLocalizedString("stats.streak", comment: "")
    }
    
    // MARK: - Categories
    enum Category {
        static let anatomy = NSLocalizedString("category.anatomy", comment: "")
        static let physiology = NSLocalizedString("category.physiology", comment: "")
        static let biochemistry = NSLocalizedString("category.biochemistry", comment: "")
        static let biophysics = NSLocalizedString("category.biophysics", comment: "")
        static let biostatistics = NSLocalizedString("category.biostatistics", comment: "")
        static let other = NSLocalizedString("category.other", comment: "")
    }
    
    // MARK: - Common
    enum Common {
        static let cancel = NSLocalizedString("common.cancel", comment: "")
        static let save = NSLocalizedString("common.save", comment: "")
        static let delete = NSLocalizedString("common.delete", comment: "")
        static let edit = NSLocalizedString("common.edit", comment: "")
        static let add = NSLocalizedString("common.add", comment: "")
        static let done = NSLocalizedString("common.done", comment: "")
        static let close = NSLocalizedString("common.close", comment: "")
        static let confirm = NSLocalizedString("common.confirm", comment: "")
        static let minutes = NSLocalizedString("common.minutes", comment: "")
        static let hours = NSLocalizedString("common.hours", comment: "")
        static let days = NSLocalizedString("common.days", comment: "")
        static let unknownSubject = NSLocalizedString("common.unknown_subject", comment: "")
        static let loading = NSLocalizedString("common.loading", comment: "")
        static let error = NSLocalizedString("common.error", comment: "")
    }
    
    // MARK: - Alerts
    enum Alert {
        static let deleteTitle = NSLocalizedString("alert.delete.title", comment: "")
        static let deleteMessage = NSLocalizedString("alert.delete.message", comment: "")
        static let deleteConfirm = NSLocalizedString("alert.delete.confirm", comment: "")
        static let cancel = NSLocalizedString("alert.cancel", comment: "")
        static let errorTitle = NSLocalizedString("alert.error.title", comment: "")
        static let errorMessage = NSLocalizedString("alert.error.message", comment: "")
    }
    
    // MARK: - Timer
    enum Timer {
        static let title = NSLocalizedString("timer.title", comment: "")
        static let start = NSLocalizedString("timer.start", comment: "")
        static let pause = NSLocalizedString("timer.pause", comment: "")
        static let resume = NSLocalizedString("timer.resume", comment: "")
        static let stop = NSLocalizedString("timer.stop", comment: "")
        static let completed = NSLocalizedString("timer.completed", comment: "")
        static let addTime = NSLocalizedString("timer.add_time", comment: "")
        static let removeTime = NSLocalizedString("timer.remove_time", comment: "")
        static let presetDurations = NSLocalizedString("timer.preset_durations", comment: "")
    }
    
    // MARK: - Calendar
    enum Calendar {
        static let title = NSLocalizedString("calendar.title", comment: "")
        static let monthly = NSLocalizedString("calendar.monthly", comment: "")
        static let noSessions = NSLocalizedString("calendar.no_sessions", comment: "")
        static let sessionsCount = NSLocalizedString("calendar.sessions_count", comment: "")
        static let today = NSLocalizedString("calendar.today", comment: "")
        static let tomorrow = NSLocalizedString("calendar.tomorrow", comment: "")
    }
    
    // MARK: - Audio Notes
    enum Audio {
        static let title = NSLocalizedString("audio.title", comment: "")
        static let record = NSLocalizedString("audio.record", comment: "")
        static let recording = NSLocalizedString("audio.recording", comment: "")
        static let ready = NSLocalizedString("audio.ready", comment: "")
        static let noteTitle = NSLocalizedString("audio.note_title", comment: "")
        static let noRecordings = NSLocalizedString("audio.no_recordings", comment: "")
        static let tts = NSLocalizedString("audio.tts", comment: "")
        static let speakText = NSLocalizedString("audio.speak_text", comment: "")
        static let speed = NSLocalizedString("audio.speed", comment: "")
        static let language = NSLocalizedString("audio.language", comment: "")
    }
    
    // MARK: - Update Alert
    enum Update {
        static let alertTitle = NSLocalizedString("update.alert.title", comment: "")
        static let alertMessage = NSLocalizedString("update.alert.message", comment: "")
        static let buttonUpdate = NSLocalizedString("update.button.update", comment: "")
        static let buttonLater = NSLocalizedString("update.button.later", comment: "")
        static let checking = NSLocalizedString("update.checking", comment: "")
        static let upToDate = NSLocalizedString("update.uptodate", comment: "")
        static let error = NSLocalizedString("update.error", comment: "")
    }
    
    // MARK: - Tab Bar
    enum TabBar {
        static let today = NSLocalizedString("tab.today", comment: "")
        static let planning = NSLocalizedString("tab.planning", comment: "")
        static let subjects = NSLocalizedString("tab.subjects", comment: "")
        static let stats = NSLocalizedString("tab.stats", comment: "")
        static let settings = NSLocalizedString("tab.settings", comment: "")
    }
}

// MARK: - Extension pour compatibilité avec l'ancien système L()
func L(_ key: String) -> String {
    return NSLocalizedString(key, comment: "")
}