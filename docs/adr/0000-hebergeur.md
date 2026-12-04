# ADR 0000 : héberger le projet chez OVHcloud

- **Statut :** accepté (choix imposé)
- **Date :** 04/12/2026
- **Décideurs :** l'équipe pédagogique du module, qui impose OVHcloud et la région. Le groupe MCL (Mehdi, Lucas, Charles) décide seulement de la façon de s'en servir.

## Contexte

Le module demande d'héberger le projet sur OVHcloud Public Cloud. Notre sujet, Jaguar Metrics, suit les constantes de patients (SpO2, fréquence cardiaque, température) et prévient les soignants.

- **Données :** fictives aujourd'hui. Avec de vrais patients, ce seraient des données de santé, qui demandent un hébergeur certifié HDS.
- **Utilisateurs :** le groupe et l'enseignant, pendant les séances.
- **Disponibilité :** une coupure n'est pas grave pour le TP. Dans un hôpital, une alerte perdue le serait.
- **Budget :** alerte à 3,00 €, donc des petites machines détruites après chaque séance.
- **Compétences :** on connaît Terraform, surtout sur AWS, mais on découvre OpenStack.

## Décision

On héberge le projet sur OVHcloud Public Cloud, dans la région DE1 (Francfort), qui n'a qu'une seule zone. On utilise des services IaaS (réseau, instances, volumes, load balancer) et un service managé, le stockage objet S3.

On utilise le S3 managé car l'héberger nous-mêmes demanderait plusieurs serveurs, des disques et des mises à jour, pour quelques fichiers à 0,007 € par Go et par mois.

## Comparaison

| Critère | Poids pour notre sujet | OVHcloud | Option B : Scaleway | Option C : AWS | Sources |
| --- | --- | --- | --- | --- | --- |
| Droit applicable, localisation des données | Fort si les données deviennent réelles | Société française, données en Allemagne avec DE1 | Société française, région Paris | Maison mère américaine : des autorités américaines peuvent demander des données, même stockées à Paris | 1, 2, 3, 4 |
| Certification HDS, service par service | Fort si les données deviennent réelles | Instances, Block Storage, Object Storage, registry et bases managées. La gateway et le load balancer ne sont pas dans la liste. Support Business ou Enterprise obligatoire | Instances, Block et Object Storage, VPC, load balancer et Kubernetes. Le registry et les bases managées ne sont pas dans la liste. Contrat HDS et support Business ou Enterprise obligatoires | Services couverts par ISO 27001, régions Paris et Francfort comprises | 5, 6, 7 |
| Services managés utiles | Moyen | Kubernetes, registry, MySQL, S3. Pas de RabbitMQ managé | Kubernetes, registry, MySQL, S3. Pas de RabbitMQ managé | Kubernetes, registry, MySQL, S3 et RabbitMQ (Amazon MQ) | 8, 9, 10 |
| Coût mensuel estimé, infra de la J1 | Fort | 26 € HT | 59 € HT | 97 € HT | 8, 9, 11 |
| Réversibilité | Moyen | API OpenStack, standard et ouverte, et S3 | API propre à Scaleway, S3 | API propre à AWS, S3 | 12 |
| Compétences du groupe | Moyen | OpenStack découvert en J1 | Aucune | Terraform déjà pratiqué sur AWS | 13 |

Le coût compare la même infra partout, allumée 730 h : 2 petites VM avec 2 Go de RAM, 2 volumes de 10 Go, un load balancer, une sortie Internet et les IP publiques, sans le trafic.

- Scaleway (Paris) : 2 `DEV1-S` avec un disque système de 8 Go, `LB-S`, Public Gateway S, 2 IP.
- AWS (Paris) : 2 `t3.small` avec un disque système de 8 Go, ALB sur 2 zones, NAT Gateway, 3 IP. 104,56 $ convertis au taux de la BCE du 04/12/2026 (1 € = 1,0801 $).

**Sources, consultées le 04/12/2026 :**

1. OVHcloud, [mentions légales](https://www.ovhcloud.com/fr/terms-and-conditions/) : siège à Roubaix.
2. OVHcloud, [régions et zones](https://www.ovhcloud.com/fr/about-us/global-infrastructure/regions/) : le site allemand est à Limburg, près de Francfort, avec une seule zone. Paris en a trois.
3. Scaleway, [conditions générales 2026](https://www-uploads.scaleway.com/Conditions_Generales_de_Services_v2026_a0028de41c.pdf) : siège à Paris.
4. CNIL, [les risques d'accès des autorités étrangères](https://cnil.fr/fr/cloud-les-risques-dune-certification-europeenne-permettant-lacces-des-autorites-etrangeres), 19/07/2024.
5. OVHcloud, [produits certifiés HDS](https://docs.ovhcloud.com/fr/guides/account-and-service-management/account-information/hds-certification), page du 02/06/2026. Elle cite encore la version 2018 du référentiel, alors que la version 2 est obligatoire depuis le 16/05/2026 (source 7). Avant d'y mettre de vraies données, il faudrait vérifier sur la [liste officielle de l'ANS](https://esante.gouv.fr/offres-services/hds/liste-des-hebergeurs-certifies).
6. Scaleway, [certification HDS](https://www.scaleway.com/fr/security-and-compliance/hds/). Scaleway y déclare aussi ne pas être qualifié SecNumCloud 3.2, et ne pas être exposé à un accès imposé par la loi d'un pays hors de l'Espace économique européen.
7. AWS, [certification HDS](https://aws.amazon.com/fr/compliance/hds/) : version 2 obtenue le 21/04/2026.
8. OVHcloud, [catalogue public des prix](https://eu.api.ovh.com/1.0/order/catalog/public/cloud?ovhSubsidiary=FR). Le détail est dans [couts.md](../couts.md).
9. Scaleway, [catalogue public des prix](https://api.scaleway.com/product-catalog/v2alpha1/public-catalog/products).
10. AWS, [Amazon MQ](https://aws.amazon.com/fr/amazon-mq/).
11. AWS, listes publiques des prix de la région Paris : [EC2](https://pricing.us-east-1.amazonaws.com/offers/v1.0/aws/AmazonEC2/current/eu-west-3/index.csv) et [load balancer](https://pricing.us-east-1.amazonaws.com/offers/v1.0/aws/AWSELB/current/eu-west-3/index.csv).
12. OpenStack, [présentation du projet](https://www.openstack.org/software/).
13. Présentation du module ALTN93, page « D'où vous partez ».

## Si nous avions eu le choix

Pour le module, oui, on aurait aussi pris OVHcloud : c'est l'option la moins chère des trois, et OpenStack nous fait comprendre ce qu'il y a derrière un cloud. AWS aurait été plus rapide à prendre en main et propose RabbitMQ managé, mais coûte presque quatre fois plus cher pour cette infra.

Pour une vraie mise en service dans un hôpital, on resterait chez un hébergeur européen, mais pas dans DE1. On prendrait la région Paris d'OVHcloud, qui a trois zones, avec l'option HDS. Il faudrait d'abord demander à OVHcloud si le load balancer et la gateway sont couverts, car ils ne sont pas dans sa liste. Scaleway, lui, couvre son load balancer.

## Conséquences

- **Positives :** un coût bas, des données dans l'Union européenne, et du code Terraform qui utilise surtout des ressources OpenStack standard.
- **Négatives (ce que nous acceptons) :**
  - DE1 n'a qu'une zone : si elle tombe, tout s'arrête.
  - Pas de RabbitMQ managé : il faudra l'héberger nous-mêmes.
  - Deux API, deux providers et trois jeux d'identifiants à gérer.
  - L'état Terraform n'a pas de verrou : une seule personne à la fois peut lancer `apply`.
- **Dépendance au fournisseur :** les instances, volumes, groupes de sécurité, load balancer et IP flottante sont des ressources OpenStack, réutilisables chez un autre hébergeur OpenStack en changeant les noms de modèles et d'images. Les buckets gardent la même API S3. Pour partir, il faudrait réécrire `network.tf`, `storage.tf` et `bootstrap/`, qui utilisent le provider `ovh`.
- **À revoir si :** on traite de vraies données de santé, on doit survivre à la perte d'une zone, ou on a besoin en J3 du plan Standard de Kubernetes managé, qui n'existe pas dans DE1 ([source](https://docs.ovhcloud.com/fr/guides/public-cloud/containers-orchestration/managed-kubernetes/datacenters-nodes-storage-flavors), 04/12/2026).
