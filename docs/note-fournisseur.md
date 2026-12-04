# Note fournisseur

Infra créée avec Terraform dans la région DE1 d'OVHcloud (Francfort), les 03 et 04/12/2026. Les manipulations faites à la main en partie A sont dans [notes-cli.md](notes-cli.md).

## Ce qu'on a créé, et ce que fait OVHcloud derrière

| Ressource | Service | Ce que fait OVHcloud |
| --- | --- | --- |
| Réseau `mcl-net` et sous-réseau `10.0.1.0/24` | Neutron | Isole un VLAN dans le vRack et distribue les adresses (DHCP) |
| Gateway `mcl-gw` | Neutron | Fait tourner un routeur avec une IP publique et le SNAT |
| Instances `mcl-web-0` et `mcl-web-1` | Nova | Choisit un serveur physique et y démarre une VM avec KVM |
| Volumes `mcl-data-0` et `mcl-data-1` | Cinder | Réserve 10 Go sur un stockage réseau répliqué et les branche sur la VM |
| Load balancer `mcl-lb` | Octavia | Crée et surveille une VM « amphora » avec HAProxy |
| IP flottante | Neutron | Réserve une IP publique et la redirige vers le load balancer |
| Bucket `mcl-assets-…` | Object Storage S3 | Répartit les objets sur plusieurs serveurs et les chiffre (AES256) |

Le réseau, la gateway et les buckets passent par l'API OVHcloud, le reste par l'API OpenStack. C'est pour ça qu'il y a deux providers dans Terraform.

## Hyperviseur

Nova cherche un serveur physique qui a assez de place, récupère l'image Debian 12 dans Glance et demande une carte réseau à Neutron. Ensuite, KVM démarre la VM. Tout se fait en arrière-plan, d'où le statut `BUILD` avant `ACTIVE`.

Le modèle `d2-2` est une part de serveur : 1 vCPU, 2 Go de RAM et 25 Go de disque. On ne voit ni la machine physique ni les autres clients. On sait seulement que nos deux instances étaient sur deux serveurs, car leurs `hostId` étaient différents. Elles restent dans la même zone : DE1 n'en a qu'une.

## Réseau

**Quel composant OpenStack porte le réseau privé ? Et la gateway ?**
C'est Neutron dans les deux cas. Le réseau privé est placé dans le vRack. La gateway est un routeur relié au réseau public (Ext-Net), visible avec `openstack router list`.

**Pourquoi une gateway est-elle nécessaire si les instances n'ont pas d'IP publique ?**
Elles doivent sortir sur Internet pour installer nginx. La gateway remplace leur adresse privée par son adresse publique (SNAT) : elles peuvent sortir, mais personne ne peut les joindre directement. Elle est aussi nécessaire pour l'IP flottante du load balancer.

Le groupe de sécurité est appliqué par Neutron sur la carte réseau de chaque VM. En partie A, le groupe `default` laissait tout passer. Le nôtre n'accepte que le port 80 depuis `10.0.1.0/24`, car c'est de là que vient le load balancer.

## Stockage

- **Volume (Cinder)** : la VM voit un disque `/dev/sdb`, mais il est ailleurs sur le réseau. Les données sont copiées plusieurs fois dans la zone, ce qui protège d'une panne de disque. Ce n'est pas une sauvegarde : si on supprime un fichier, il disparaît de toutes les copies.
- **Objet (S3)** : on envoie et on lit des fichiers par HTTPS, sans disque à monter. L'accès dépend des clés et de la politique de l'utilisateur.

## Ce qui reste à notre charge

OVHcloud s'occupe du bâtiment, des serveurs, de l'hyperviseur, du réseau physique et du stockage. Nous gérons les mises à jour de Debian, nginx, les règles réseau, les clés, les sauvegardes et la suppression des ressources. Une ressource oubliée est facturée même si elle ne sert à rien.
