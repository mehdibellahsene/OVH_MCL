# Fiche sujet : Jaguar Metrics

**Groupe :** MCL

**Membres :** Mehdi, Lucas, Charles

## 1. Contexte

À l'hôpital, les soignants ne peuvent pas rester en permanence auprès de chaque patient. Jaguar Metrics mesure la SpO2 (oxygène dans le sang), la fréquence cardiaque et la température des patients, garde l'historique et prévient les soignants quand une valeur est anormale.

On repart d'un ancien projet de Mehdi, qui utilise déjà RabbitMQ et MySQL avec des capteurs simulés. Aujourd'hui, un seul programme Java enregistre les mesures et les alertes. On veut le séparer en plusieurs services.

## 2. Acteurs

| Acteur | Ce qu'il fait dans le système |
| --- | --- |
| Soignant | Regarde les mesures en direct et l'historique, prend en charge les alertes |
| Administrateur | Ajoute les patients et les capteurs, règle les seuils d'alerte |
| Capteur (simulé) | Envoie une mesure toutes les quelques secondes |

## 3. Parcours principal

1. L'administrateur ajoute un patient fictif et lui associe un capteur.
2. Le simulateur envoie des mesures normales, visibles sur le tableau de bord.
3. On envoie une mesure anormale (SpO2 à 82 %).
4. Une alerte critique s'affiche sur le tableau de bord.
5. Le soignant prend en charge l'alerte et consulte l'historique du patient.

## 4. Services

| Service | Rôle | Données |
| --- | --- | --- |
| `patients` | Gère les patients et leurs capteurs | Patients, capteurs |
| `mesures` | Vérifie et enregistre les mesures reçues | Mesures |
| `alertes` | Compare les mesures aux seuils et gère les alertes | Alertes, seuils |

Il y a aussi un simulateur de capteurs et un tableau de bord web, qui n'ont pas de base de données.

## 5. Échange asynchrone

`mesures` → événement `mesure.enregistree` → `alertes`

Les capteurs envoient des mesures en continu. Si `alertes` est en panne, `mesures` doit quand même pouvoir les enregistrer. Les messages restent dans la file RabbitMQ et `alertes` les traite quand il redémarre.

## 6. Données

Les patients sont fictifs et les mesures sont générées par le simulateur. On n'utilise pas de vraies données de santé.

- [x] Données synthétiques ou anonymisées uniquement

## 7. Composant IA

Pas prévu pour l'instant.

## 8. Stack

- Back-end : Java 17, Spring Boot
- Front : Node.js (Express, Socket.IO), repris de l'ancien projet
- Base de données : MySQL 8, une base par service
- Broker : RabbitMQ

---

### Validation enseignant

| Vérification | OK |
| --- | --- |
| Au moins 3 services avec de la logique métier et de la persistance (CDC-01) | ☐ |
| Au moins un échange asynchrone plausible (CDC-02) | ☐ |
| Parcours principal réaliste, rejouable en quelques minutes | ☐ |
| Aucune donnée réelle | ☐ |
| Taille compatible avec les 4 journées | ☐ |

Décision : ☐ validé  ☐ validé avec réserves : ________________  ☐ à revoir
