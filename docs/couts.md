# Estimation des coûts

**Prix relevés le :** 03/12/2026, vérifiés le 04/12/2026
**Source :** [catalogue public OVHcloud](https://eu.api.ovh.com/1.0/order/catalog/public/cloud?ovhSubsidiary=FR)
**Devise :** euros, hors taxes (TVA 20 %)
**Base :** 730 h par mois

## 1. Hypothèses

- Région DE1 (Francfort), tarifs à l'heure, sans engagement.
- Les instances sont facturées à la seconde, de `ACTIVE` jusqu'à la suppression. Une instance éteinte est facturée comme une instance allumée ([guide de facturation](https://docs.ovhcloud.com/fr/guides/public-cloud/cross-functional/analyze-billing), consulté le 04/12/2026).
- Le trafic des instances et le trafic sortant du stockage objet sont gratuits (même guide).
- 2 instances, sans autoscaling en J1.
- Stockage objet : 1 Go compté pour les fichiers de l'application. L'état Terraform pèse environ 40 Ko par version.
- Pas de modèle d'IA.

## 2. Détail

| Ressource (nom Terraform) | Quantité | Prix unitaire horaire | Par mois, allumé en continu | En J1 (heures réelles) |
| --- | --- | --- | --- | --- |
| `ovh_cloud_gateway.gw` (modèle S) | 1 | 0,0028 € | 2,04 € | 0,006 € (2 h) |
| `openstack_compute_instance_v2.web` (`d2-2`) | 2 | 0,0104 € | 15,18 € | 0,042 € (4 h en tout) |
| `openstack_blockstorage_volume_v3.data` (`classic`) | 2 × 10 Go | 0,000059 € par Go | 0,86 € | 0,006 € |
| `openstack_lb_loadbalancer_v2.web` (`small`) | 1 | 0,0083 € | 6,06 € | 0,014 € (1 h 40) |
| `openstack_networking_floatingip_v2.lb` | 1 | 0,0027 € | 1,97 € | 0,004 € (1 h 40) |
| `ovh_cloud_storage_object_bucket.assets` | 1 Go | 0,00000972 € par Go | 0,01 € | moins de 0,001 € |
| `ovh_cloud_storage_object_bucket.tfstate` (bootstrap) | environ 40 Ko par version | 0,00000972 € par Go | moins de 0,01 € | moins de 0,001 € |
| **Total** | | **0,0358 €** | **26,13 € HT (31,35 € TTC)** | **environ 0,07 € HT** |

La colonne J1 compte aussi la VM et les volumes créés à la main en partie A.

Les autres ressources de `terraform state list` ne sont pas facturées : réseau et sous-réseau, groupe de sécurité, attachements des volumes, configuration du load balancer, utilisateurs S3, clés et politiques.

## 3. Scénarios

| Scénario | Coût mensuel | Ce qui change |
| --- | --- | --- |
| Détruit après chaque utilisation | environ 1 € HT | 4 journées de 7 h, soit 28 h. Seul le bucket d'état reste entre les séances |
| Oublié pendant un mois | 26,13 € HT | Tout reste allumé. Les 3,00 € de l'alerte sont dépassés en 3 jours et demi |
| Charge maximale | 42,17 € HT | Pas d'autoscaling en J1. On passe à la main de 2 à 4 instances (`instance_count = 4`), avec leurs volumes |
| « Production » | environ 490 € HT | Voir le détail ci-dessous |

Détail du scénario « Production », dans la région Paris (3 zones) :

| Ressource | Par mois |
| --- | --- |
| 3 instances `b3-8`, une par zone | 112,13 € |
| MySQL managé, plan Production, 2 nœuds `b3-8` | 344,85 € |
| Gateway M et load balancer M | 23,29 € |
| Volumes, 3 × 50 Go | 6,46 € |
| IP flottante | 1,97 € |
| Sauvegardes dans une autre région, 100 Go de stockage objet | 0,71 € |
| **Total** | **489,41 € HT** |

Avec de vraies données de santé, il faudrait ajouter le support Business ou Enterprise, obligatoire pour l'option HDS. Il n'est pas compté ici.

## 4. Estimé et réel

| Date | Estimé | Relevé dans le *Cost center* | Écart et explication |
| --- | --- | --- | --- |
| 03 et 04/12/2026 | environ 0,07 € HT | 0,28 € pour tout le projet | Le projet est partagé avec d'autres groupes, donc ce montant compte aussi leurs ressources. On refera la comparaison quand on aura notre propre projet |

Durées utilisées pour l'estimation :

| Date | Ce qui a tourné | Durée |
| --- | --- | --- |
| 03/12, 16 h 09 à 16 h 33 | Partie A : 1 instance et son volume | 25 min |
| 03/12, 18 h 10 à 18 h 45 | Partie C, créée étape par étape jusqu'au load balancer | 15 à 35 min selon la ressource |
| 04/12, 12 h 38 à 14 h 00 | Infra complète, détruite et recréée une fois (étape C9) | environ 1 h 25 |

## 5. Optimisations

| Piste | Gain chiffré | Ce qu'on perd | Retenue ? |
| --- | --- | --- | --- |
| Tout détruire après chaque séance | environ 25 € par mois | 3 minutes pour recréer l'infra, l'adresse publique change, les volumes sont effacés | Oui |
| Passer les 2 instances au tarif mensuel (5,71 € au lieu de 7,59 €) | 3,76 € par mois | Le mois entier est dû, même si on détruit avant | Non, l'infra ne tourne que quelques heures |
| Garder une seule instance | 8,02 € par mois | La répartition de charge et la reprise si une instance tombe | Non, c'est l'objet du TP |
| Supprimer le load balancer et mettre l'IP publique sur une instance | 6,06 € par mois | Les instances ne sont plus cachées et il n'y a plus de contrôle de santé | Non, pour la sécurité |

## 6. Alerte et teardown

**Alerte de budget :** seuil de 3,00 €, relevé le 03/12/2026. OVHcloud envoie un mail quand la consommation prévue dépasse le seuil. Rien n'est coupé, il faut détruire soi-même. Pour l'instant, le projet est partagé avec d'autres groupes, donc le seuil compte aussi leurs ressources.

**Destruction**, depuis le dossier `infra/`, dans un terminal préparé comme dans le [README](../README.md#déployer) :

```bash
# 1. Vider le bucket de l'application : un bucket non vide ne peut pas être supprimé
EP=$(terraform output -raw s3_endpoint); B=$(terraform output -raw s3_bucket)
KEY=$(terraform output -raw s3_access_key_id); SECRET=$(terraform output -raw s3_secret_access_key)
AWS_ACCESS_KEY_ID=$KEY AWS_SECRET_ACCESS_KEY=$SECRET \
  aws --endpoint-url "$EP" --region de s3 rm "s3://$B" --recursive
# 2. Tout détruire, sauf le bootstrap
terraform destroy
```

Sortie attendue : `Destroy complete! Resources: 24 destroyed.`

**Vérification qu'il ne reste rien de facturé :**

```bash
terraform state list
for r in "server" "volume" "volume snapshot" "floating ip" "router" "loadbalancer"; do
  echo "== $r"; openstack $r list
done
openstack network list | grep mcl
```

Sortie attendue : seulement les titres `== …`, sans aucune ligne en dessous. C'est ce qu'on a obtenu le 04/12/2026 à 14 h. Si une ressource apparaît sans le préfixe `mcl`, elle est à un autre groupe : ne pas la supprimer.

**Ce qui reste volontairement :** le bucket d'état `mcl-tfstate-…`, jusqu'à la fin du module. Sa suppression est décrite dans le [README](../README.md#fin-du-module).
