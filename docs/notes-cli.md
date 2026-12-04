# Notes CLI (partie A)

Manipulations faites le 03/12/2026 dans la région DE1, avec le préfixe `mcl`.

## Réseau, VM et volume

**Juste après `server create`, quel est le statut de la VM ? Pourquoi la commande rend-elle la main avant que la VM ne tourne ?**
Le statut est `BUILD`. L'API enregistre seulement la demande, puis Nova crée la VM en arrière-plan. On a relancé `openstack server show` jusqu'à obtenir `ACTIVE`.

**Où apparaît le volume dans `lsblk` ? Qu'est-ce que ce disque, physiquement ?**
Il apparaît comme `/dev/sdb`, 10 Go, sans partition. Le disque système est `/dev/sda`, 25 Go. Le volume n'est pas un disque du serveur physique : c'est un espace de stockage réseau répliqué, géré par Cinder et branché à chaud sur la VM.

**Quel groupe de sécurité est appliqué à la VM ? Que laisse-t-il passer ?**
Le groupe `default`, sur les deux cartes réseau de la VM. Il laisse tout passer, en entrée comme en sortie, en IPv4 et en IPv6.

## Les appels d'API derrière la CLI

| Commande | Service appelé en premier | Service qui répond à la demande | Méthode HTTP et chemin |
| --- | --- | --- | --- |
| `server list` | Keystone | Nova | `GET /v2.1/<project_id>/servers/detail` |
| `volume list` | Keystone | Cinder | `GET /v3/<project_id>/volumes/detail` |

Adresses dans DE1 :

- Keystone : `https://auth.cloud.ovh.net/v3`
- Nova : `https://compute.de1.cloud.ovh.net/v2.1`
- Neutron : `https://network.compute.de1.cloud.ovh.net/`
- Cinder : `https://volume.compute.de1.cloud.ovh.net/v3`

La CLI fait aussi des appels en plus pour afficher des noms. Par exemple, `server list` demande à Glance le nom de l'image, et `volume list` demande à Nova le nom de la VM.
