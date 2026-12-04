# Récapitulatif de l'hébergement

**Dernière mise à jour :** 04/12/2026
**Vérifié avec :** `terraform state list` du 04/12/2026 (24 ressources dans `infra/`, 4 dans `infra/bootstrap/`)

## 1. Vue d'ensemble

```
                         Internet
                            │
                            │ HTTP, port 80
 PUBLIC                     ▼
            IP flottante (openstack_networking_floatingip_v2.lb)
 ───────────────────────────┼──────────────────────────────────────────
 PRIVÉ                      ▼
            Load balancer mcl-lb (openstack_lb_loadbalancer_v2.web)
                            │ HTTP, port 80, chacun son tour
              ┌─────────────┴─────────────┐
              ▼                           ▼
          mcl-web-0                   mcl-web-1
          (nginx)                     (nginx)
              │                           │
          mcl-data-0                  mcl-data-1
          (10 Go, /data)              (10 Go, /data)

     Réseau mcl-net, sous-réseau mcl-subnet : 10.0.1.0/24
                            │
            Gateway mcl-gw (ovh_cloud_gateway.gw)
                            │ sortie seulement (SNAT)
                            ▼
                         Internet

 À PART : stockage objet S3, joint en HTTPS avec des clés
          mcl-assets-…  : fichiers de l'application
          mcl-tfstate-… : état Terraform
```

| | |
| --- | --- |
| Fournisseur, projet | OVHcloud Public Cloud, projet partagé avec d'autres groupes pour l'instant. Nos ressources portent le préfixe `mcl`. Chaque groupe aura son propre projet plus tard |
| Région, zones | DE1 (Francfort), une seule zone (`nova`). Stockage objet dans la région `DE` |
| Environnements | Cloud uniquement en J1. L'application en local arrive en J2 |
| Point d'entrée | `terraform output -raw app_url`. L'adresse change à chaque recréation |
| Code d'infrastructure, état distant | Dossier `infra/`. État dans le bucket `mcl-tfstate-…`, créé par `infra/bootstrap/` |

## 2. Où est quoi ?

« En place » veut dire décrit dans Terraform et testé le 04/12/2026. L'infra est détruite après chaque séance et recréée en 3 minutes. Seul le bucket d'état reste en permanence.

| Composant | Rôle | Service OVHcloud | Région / zone | Réseau | Managé ou auto-hébergé | Décrit dans | Statut |
| --- | --- | --- | --- | --- | --- | --- | --- |
| `mcl-net`, `mcl-subnet` | Réseau des instances | Private Network (Neutron, vRack) | DE1 | Privé | Managé | `network.tf` | En place |
| `mcl-gw` | Sortie vers Internet et lien avec l'IP flottante | Gateway S | DE1 | Public et privé | Managé | `network.tf` | En place |
| Groupe de sécurité `mcl-web` | Filtre le trafic des instances | Neutron | DE1 | Privé | Managé, règles à nous | `security.tf` | En place |
| `mcl-web-0`, `mcl-web-1` | Serveurs web nginx | Instances `d2-2` (Nova) | DE1 / `nova` | Privé | Auto-hébergé | `compute.tf` | En place |
| `mcl-data-0`, `mcl-data-1` | Disques de données, montés sur `/data` | Block Storage `classic` (Cinder) | DE1 / `nova` | Privé | Managé | `compute.tf` | En place |
| `mcl-lb` | Répartit les requêtes et surveille les instances | Load Balancer `small` (Octavia) | DE1 | Privé | Managé | `loadbalancer.tf` | En place |
| IP flottante | Seule adresse publique de l'application | Floating IP | DE1 | Public | Managé | `loadbalancer.tf` | En place |
| Bucket `mcl-assets-…` | Fichiers de l'application | Object Storage S3 | DE | Public, avec clés | Managé | `storage.tf` | En place |
| Bucket `mcl-tfstate-…` | État Terraform | Object Storage S3 | DE | Public, avec clés | Managé | `bootstrap/main.tf` | En place |
| État du bootstrap | Suivi du bucket d'état et de ses clés | Aucun : fichier local | PC de Charles | Aucun | Auto-hébergé | `bootstrap/` | En place |
| Image système | Debian 12 des instances | Catalogue d'images (Glance) | DE1 | Aucun | Managé | `variables.tf` | En place |
| Images de conteneurs | Images de Jaguar Metrics | Registry privé | | | Managé | | Prévu (J3) |
| Secrets | Identifiants et clés | Aucun : fichiers locaux ignorés par Git, et état Terraform | PC du groupe, DE | Aucun | Auto-hébergé | Section 5 | En place |
| Sauvegardes | Copie des données | Aucun, sauf les versions de l'état | DE | Aucun | | | Prévu (J3) |
| DNS | Nom de domaine | Aucun, on utilise l'adresse IP | | | | | Pas prévu en J1 |
| Journaux | Démarrage et nginx | Console de l'instance, fichiers dans la VM | DE1 | Privé | Auto-hébergé | `cloud-init.yaml.tftpl` | En place, centralisés plus tard |
| Code | Terraform et documentation | Aucun : GitHub | | Public | Managé par GitHub | Ce dépôt | En place |
| Services `patients`, `mesures`, `alertes`, MySQL et RabbitMQ | Application Jaguar Metrics | À choisir | | | À choisir | [Fiche sujet](fiche-sujet.md) | Prévu (J2 et J3) |

## 3. Données

| Donnée | Où elle est stockée | Nature | Sauvegarde | Durée de conservation |
| --- | --- | --- | --- | --- |
| Page web de test | Disque système des instances | Synthétique, générée au démarrage | Aucune, recréée par cloud-init | Jusqu'au `destroy` |
| Journal des démarrages (`/data/boots.log`) | Volumes `mcl-data-0` et `mcl-data-1`, non chiffrés | Synthétique | Aucune | Jusqu'au `destroy` |
| Fichiers de l'application | Bucket `mcl-assets-…`, chiffré (AES256) | Un fichier de test | Aucune | Vidé avant chaque `destroy` |
| État Terraform | Bucket `mcl-tfstate-…`, chiffré (AES256) | Sensible : contient les clés S3 | Versions précédentes gardées dans le même bucket | Jusqu'à la fin du module |
| Patients, mesures et alertes | Pas encore dans le cloud | Synthétique. Données de santé si le projet devenait réel | À définir en J3 | À définir |

Avec de vraies données de santé, il faudrait un projet avec l'option HDS, des volumes chiffrés (type `classic-luks`, au même prix, si la région le propose) et HTTPS. Les raisons sont dans l'[ADR hébergeur](adr/0000-hebergeur.md).

## 4. Qui gère quoi ?

| Couche | OVHcloud | Nous |
| --- | --- | --- |
| Matériel, hyperviseur | Tout : bâtiment, serveurs, réseau physique, KVM, stockage répliqué | Rien, on choisit seulement la région |
| Système, nœuds, control plane | Les API OpenStack, la gateway et la VM du load balancer | Debian, ses mises à jour, nginx, cloud-init |
| Base, broker | Rien en J1 | Rien en J1, choix à faire en J3 |
| Application, données, accès | Le stockage des buckets et des volumes | Le code, les règles réseau, les clés, les sauvegardes, la suppression des ressources |

## 5. Flux et accès

| Source | Destination | Port, protocole | Pourquoi | Règle (fichier) |
| --- | --- | --- | --- | --- |
| Internet | IP flottante, puis `mcl-lb` | 80, HTTP | Accès à l'application | `openstack_lb_listener_v2.http` (`loadbalancer.tf`) |
| `mcl-lb` (10.0.1.0/24) | Instances | 80, HTTP | Requêtes et contrôle de santé toutes les 10 s | `http_in` (`security.tf`) |
| Instances | Internet, par la gateway | Tous, IPv4 | Installation de nginx et mises à jour | `all_out` (`security.tf`) |
| PC du groupe | API OpenStack et OVHcloud | 443, HTTPS | CLI et Terraform | Identifiants `OS_*` et `OVH_*` |
| PC du groupe | Stockage objet S3 | 443, HTTPS | État Terraform, fichiers de test | Politiques S3 (`storage.tf`, `bootstrap/main.tf`) |

Il n'y a pas d'accès SSH : le port 22 est fermé et aucune clé n'est installée. Pour voir ce qui se passe sur une instance, on lit `openstack console log show mcl-web-0`.

| Identité | Droits | Utilisée par | Où est le secret | Comment le révoquer |
| --- | --- | --- | --- | --- |
| Utilisateur OpenStack « Mehdi-Lucas-Charles » | Quatre rôles : Compute Operator, Network Operator, Volume Operator et LoadBalancer Operator. Pas de rôle Administrator | CLI et provider `openstack` | Mot de passe demandé par `openrc.sh`, jamais écrit dans le fichier | Espace client, Utilisateurs et rôles : changer le mot de passe ou supprimer l'utilisateur |
| Compte de service OVHcloud | API OVHcloud du projet, droits donnés par l'enseignant | Provider `ovh` | `openrc.sh` sur nos PC, ignoré par Git | Demander à l'enseignant de le supprimer |
| Utilisateur S3 de l'application (`ovh_cloud_project_user.assets`) | Lire, écrire et supprimer dans `mcl-assets-…` seulement | Tests avec la CLI `aws` | État Terraform distant | `terraform apply -replace=ovh_cloud_project_user_s3_credential.assets` |
| Utilisateur S3 de l'état (`ovh_cloud_project_user.tfstate`) | Lire, écrire et supprimer dans `mcl-tfstate-…` seulement | Backend Terraform | État local du bootstrap, sur le PC de Charles | `terraform -chdir=bootstrap apply -replace=ovh_cloud_project_user_s3_credential.tfstate` |

On a vérifié la séparation le 04/12/2026 : avec les clés de l'application, lister le bucket d'état renvoie `AccessDenied`.

## 6. Points de défaillance uniques

| Composant | S'il tombe… | Accepté, ou traité dans le PRA ? |
| --- | --- | --- |
| Région DE1 (une seule zone) | Tout s'arrête, y compris les buckets | Accepté en J1, à traiter dans le PRA (J3) |
| Load balancer | L'application n'est plus joignable, même si les instances marchent | Accepté, géré par OVHcloud |
| Gateway | Plus de sortie Internet, et l'IP flottante ne répond plus | Accepté, gérée par OVHcloud |
| Un volume de données | Les fichiers de ce volume sont perdus, il n'y a pas de copie | Accepté, données de test. À traiter dans le PRA |
| État Terraform distant | Terraform ne sait plus ce qu'il gère. On peut revenir à une version précédente du fichier | Accepté, bucket versionné |
| PC de Charles (état du bootstrap) | On perd le suivi du bucket d'état et ses clés | Accepté en J1. À traiter : partager les clés avec le groupe |

Une instance n'est pas un point unique : si elle ne répond plus, le load balancer envoie tout à l'autre. C'est configuré, mais on ne l'a pas encore testé en arrêtant une instance.
