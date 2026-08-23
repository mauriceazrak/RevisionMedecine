# Envoyer un message à tous les utilisateurs (bandeau dans l'app)

Le message s'affiche en bandeau en bas de l'écran d'accueil, à l'ouverture de
l'app. Il vit dans **un seul enregistrement CloudKit** que vous éditez depuis le
navigateur — **aucune mise à jour de l'app n'est nécessaire**.

Messages en **français uniquement**.

---

## Configuration (une seule fois)

1. Ouvrir le **tableau de bord CloudKit** : https://icloud.developer.apple.com/dashboard
2. Choisir le conteneur **iCloud.com.MauriceAZRAK.RevisionMedecine**.
3. Aller dans **Schema → Record Types**, créer un type nommé exactement :

   ```
   Announcement
   ```

   avec ces champs :

   | Champ       | Type       | Rôle |
   |-------------|------------|------|
   | `message`   | String     | Le texte du message (requis) |
   | `title`     | String     | Titre facultatif (ex. « Bonne rentrée ! ») |
   | `active`    | Int (Int64)| 1 = affiché, 0 = masqué |
   | `startDate` | Date/Time  | Facultatif : afficher à partir de cette date |
   | `endDate`   | Date/Time  | Facultatif : masquer après cette date |

   Aucun index n'est nécessaire (l'app lit l'enregistrement par son nom).

4. **Déployer le schéma en Production** : bouton **Deploy Schema Changes to
   Production**. Sans ça, l'app publiée sur l'App Store ne verra rien.

---

## Publier un message

1. Dans le tableau de bord, sélectionner **Data**, base **Public Database**,
   environnement **Production** (c'est celui des apps de l'App Store).
2. Créer un enregistrement de type **Announcement** dont le **Record Name**
   (identifiant) vaut EXACTEMENT :

   ```
   currentAnnouncement
   ```

3. Remplir `message` (et `title` si voulu), mettre `active = 1`, **Save**.
4. C'est envoyé : chaque utilisateur voit le bandeau à sa prochaine ouverture.

## Changer ou retirer le message

- **Nouveau message** : rééditer le même enregistrement `currentAnnouncement`,
  changer le texte, **Save**. Le nouveau texte réapparaît même chez ceux qui
  avaient fermé le précédent (l'app détecte que le contenu a changé).
- **Masquer** : mettre `active = 0` (ou vider `message`), **Save**.
- **Programmer** : renseigner `startDate` / `endDate`.

---

## Bon à savoir

- Le bandeau n'apparaît **qu'à l'ouverture de l'app** (ce n'est pas une
  notification push). C'est le compromis choisi : simple, sans serveur, et il
  touche tout le monde sans dépendre d'une autorisation de notifications.
- Chaque message ne s'affiche **qu'une fois** par utilisateur : dès qu'il le
  ferme, il ne le revoit plus — sauf si vous changez le texte.
- Le premier lancement suivant une mise à jour montre d'abord l'écran
  « Nouveautés » ; le bandeau d'annonce attend son tour (pas de superposition).
- L'environnement **Development** du tableau de bord sert aux tests depuis Xcode ;
  l'**App Store lit la Production**. Créez donc l'enregistrement en Production
  pour toucher vos vrais utilisateurs.
