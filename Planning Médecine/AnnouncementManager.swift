//
//  AnnouncementManager.swift
//  Planning Médecine
//
//  Message ponctuel diffusé à tous les utilisateurs (ex. « bonne rentrée »),
//  sans mise à jour de l'app et sans serveur. Le message vit dans un unique
//  enregistrement de la base CloudKit PUBLIQUE, que l'on édite depuis le
//  tableau de bord CloudKit. L'app le lit au lancement et l'affiche en bandeau.
//
//  Isolé de CloudKitManager (qui gère la synchro privée des données) : ce
//  gestionnaire ne touche qu'à la base publique, en lecture seule.
//
//  --- Configuration côté tableau de bord CloudKit (une seule fois) ---
//  Base : Public Database
//  Type d'enregistrement : « Announcement »
//  Un seul enregistrement, dont le Record Name (identifiant) vaut EXACTEMENT :
//      currentAnnouncement
//  Champs :
//    • message   (String)  — le texte, en français. Requis.
//    • title     (String)  — titre facultatif (ex. « Bonne rentrée ! »).
//    • active    (Int64)   — 1 pour afficher, 0 pour masquer.
//    • startDate (Date/Time) — facultatif : afficher à partir de cette date.
//    • endDate   (Date/Time) — facultatif : masquer après cette date.
//  Pour changer de message : on réédite ce même enregistrement (le texte
//  différent réapparaît même chez ceux qui avaient fermé le précédent).
//

import CloudKit
import SwiftUI

struct AppAnnouncement: Equatable {
    let title: String?
    let message: String

    /// Empreinte du contenu : sert à ne réafficher un message fermé que s'il a changé.
    var contentHash: String {
        "\(title ?? "")|\(message)"
    }
}

@MainActor
final class AnnouncementManager: ObservableObject {
    static let shared = AnnouncementManager()

    @Published var current: AppAnnouncement?

    private let container = CKContainer(identifier: "iCloud.com.MauriceAZRAK.RevisionMedecine")
    private let recordName = "currentAnnouncement"
    private let dismissedHashKey = "dismissedAnnouncementHash"

    private var didFetch = false

    private init() {}

    /// Va chercher l'annonce publique et l'expose si elle doit être affichée.
    /// Silencieuse en cas d'échec (réseau, enregistrement absent) : une annonce
    /// est un bonus, jamais un point de blocage.
    func fetchIfNeeded() {
        guard !didFetch else { return }
        didFetch = true

        let recordID = CKRecord.ID(recordName: recordName)
        container.publicCloudDatabase.fetch(withRecordID: recordID) { [weak self] record, error in
            guard let self, let record, error == nil else { return }
            Task { @MainActor in
                self.apply(record)
            }
        }
    }

    private func apply(_ record: CKRecord) {
        // Actif ?
        let active = (record["active"] as? Int64) ?? 1
        guard active == 1 else { return }

        // Message présent ?
        let message = (record["message"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        guard !message.isEmpty else { return }

        // Dans la fenêtre de dates ?
        let now = Date()
        if let start = record["startDate"] as? Date, now < start { return }
        if let end = record["endDate"] as? Date, now > end { return }

        let title = (record["title"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines)
        let announcement = AppAnnouncement(
            title: (title?.isEmpty == false) ? title : nil,
            message: message
        )

        // Déjà fermé ce message précis ?
        let dismissed = UserDefaults.standard.string(forKey: dismissedHashKey)
        guard announcement.contentHash != dismissed else { return }

        current = announcement
    }

    /// Ferme l'annonce courante et retient qu'elle a été vue (elle ne reviendra
    /// que si le texte change).
    func dismissCurrent() {
        if let hash = current?.contentHash {
            UserDefaults.standard.set(hash, forKey: dismissedHashKey)
        }
        current = nil
    }
}
