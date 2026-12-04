# Jaguar Metrics : infrastructure OVHcloud

Projet du groupe MCL (Mehdi, Lucas, Charles), module ALTN93 Intégration du Cloud.

Jaguar Metrics suit les constantes de patients fictifs et prévient les soignants quand une valeur est anormale. Le dépôt contient pour l'instant l'infrastructure de la J1, décrite avec Terraform : deux serveurs web privés derrière un load balancer, des volumes, un bucket S3 et un état Terraform distant.

```
Internet ─► IP flottante ─► Load balancer ─► web-0 et web-1 (réseau privé 10.0.1.0/24)
                                             └─► Gateway ─► Internet (sortie seulement)
```

## Documents

| Document | Contenu |
| --- | --- |
| [Fiche sujet](docs/fiche-sujet.md) | Le projet et ses services, validé en J1 |
| [Note fournisseur](docs/note-fournisseur.md) | Ce qu'on a créé et ce que fait OVHcloud derrière |
| [Notes CLI](docs/notes-cli.md) | Manipulations OpenStack à la main (partie A) |
| [ADR 0000 : hébergeur](docs/adr/0000-hebergeur.md) | Pourquoi OVHcloud, comparé à Scaleway et AWS |
| [Hébergement](docs/hebergement.md) | Où est quoi, qui gère quoi, flux et accès |
| [Coûts](docs/couts.md) | 26 € HT par mois si tout reste allumé, environ 1 € si on détruit après chaque séance |
| [Validation](docs/validation.txt) | Sorties de `validate`, `tflint` et `checkov` |
| [Journal IA](docs/journal-ia.md) | Ce qui a été généré, corrigé et vérifié |
| [Énoncé](enonce.md) | Sujet du TP |

## Prérequis

- Un terminal Linux ou WSL avec Terraform 1.6 ou plus, la CLI OpenStack avec l'extension Octavia, la CLI AWS v2 et Git. TFLint et Checkov servent à la validation.
- Un projet Public Cloud OVHcloud avec un réseau privé (vRack) activé.
- Un utilisateur OpenStack avec les rôles Compute Operator, Network Operator, Volume Operator et LoadBalancer Operator. Network Operator suffit pour les groupes de sécurité.
- Un compte de service OVHcloud (`OVH_CLIENT_ID` et `OVH_CLIENT_SECRET`).

Aucun secret n'est dans le dépôt. Les fichiers `openrc.sh`, `terraform.tfvars`, `backend.hcl` et les états sont ignorés par Git.

## Déployer

### 1. Charger les identifiants

Télécharger `openrc.sh` depuis l'espace client (région DE1), le placer à la racine du dépôt et y ajouter les trois lignes `export OVH_…` de [infra/openrc.sh.example](infra/openrc.sh.example). Puis, dans chaque nouveau terminal :

```bash
source openrc.sh                           # demande le mot de passe OpenStack
openstack token issue -f value -c expires  # doit afficher une date
cd infra
```

### 2. Créer le bucket de l'état (une seule fois)

```bash
cp bootstrap/terraform.tfvars.example bootstrap/terraform.tfvars   # mettre l'ID du projet et le préfixe
terraform -chdir=bootstrap init
terraform -chdir=bootstrap apply                                   # 4 ressources
```

Garder `bootstrap/terraform.tfstate` : il contient les clés du bucket et n'existe que sur le PC où on l'a créé.

### 3. Configurer Terraform

```bash
cp terraform.tfvars.example terraform.tfvars   # mêmes valeurs que pour le bootstrap
cp backend.hcl.example backend.hcl             # mettre le nom du bucket, affiché par la commande suivante
terraform -chdir=bootstrap output -raw bucket
```

Les clés du bucket d'état sont à charger dans chaque nouveau terminal :

```bash
export AWS_ACCESS_KEY_ID=$(terraform -chdir=bootstrap output -raw aws_access_key_id)
export AWS_SECRET_ACCESS_KEY=$(terraform -chdir=bootstrap output -raw aws_secret_access_key)
```

### 4. Créer l'infrastructure

```bash
terraform init -backend-config=backend.hcl
terraform plan -out=tfplan      # 24 to add
terraform apply tfplan          # environ 3 minutes
```

### 5. Vérifier

```bash
openstack loadbalancer member list mcl-web -c name -c operating_status   # remplacer mcl par le préfixe choisi
for i in 1 2 3 4; do curl -s "$(terraform output -raw app_url)" | grep h1; done
```

Les deux membres doivent être `ONLINE` et les réponses alterner entre `web-0` et `web-1`. Si ce n'est pas encore le cas, attendre une à deux minutes que nginx soit installé.

L'état distant n'a pas de verrou : une seule personne à la fois lance `apply` ou `destroy`.

## Détruire

À faire après chaque séance, car tout ce qui existe est facturé.

```bash
# Vider le bucket de l'application, avec ses propres clés
EP=$(terraform output -raw s3_endpoint); B=$(terraform output -raw s3_bucket)
KEY=$(terraform output -raw s3_access_key_id); SECRET=$(terraform output -raw s3_secret_access_key)
AWS_ACCESS_KEY_ID=$KEY AWS_SECRET_ACCESS_KEY=$SECRET \
  aws --endpoint-url "$EP" --region de s3 rm "s3://$B" --recursive

terraform destroy               # 24 destroyed

# Contrôle : il ne doit rester aucune ressource à notre préfixe (mcl).
# Le projet est partagé pour l'instant : ne pas supprimer celles des autres groupes.
for r in "server" "volume" "volume snapshot" "floating ip" "router" "loadbalancer"; do
  echo "== $r"; openstack $r list
done
```

Le bucket d'état reste en place entre les séances. Il coûte moins d'un centime par mois.

### Fin du module

Une fois l'infra détruite, on vide le bucket d'état avec toutes ses versions, puis on détruit le bootstrap. On ne l'a pas encore fait, puisque ce bucket sert jusqu'à la fin du module.

```bash
B=$(terraform -chdir=bootstrap output -raw bucket); EP=https://s3.de.io.cloud.ovh.net
for q in Versions DeleteMarkers; do
  aws --endpoint-url "$EP" --region de s3api list-object-versions --bucket "$B" \
      --query "$q[].[Key,VersionId]" --output text |
  while read -r k v; do
    [ "$k" = "None" ] && continue
    aws --endpoint-url "$EP" --region de s3api delete-object --bucket "$B" --key "$k" --version-id "$v"
  done
done
terraform -chdir=bootstrap destroy
```

## Validation du code

Contrôles passés le 04/12/2026, sorties complètes dans [docs/validation.txt](docs/validation.txt) :

| Outil | Résultat |
| --- | --- |
| `terraform fmt -check -recursive` | Rien à corriger |
| `terraform validate` (`infra/` et `bootstrap/`) | Valide |
| `tflint --recursive` | 0 avertissement |
| `checkov -d .` | 5 contrôles réussis, 0 échec |

Il n'y a donc aucune alerte à justifier. Mais Checkov n'a des règles que pour les ressources OpenStack, pas pour les ressources `ovh_*` (réseau, gateway, buckets). En relisant le code, on a relevé ces points, acceptés pour la J1 :

| Point | Pourquoi on l'accepte |
| --- | --- |
| HTTP sans TLS sur le load balancer | Pas de nom de domaine, et la page ne contient que des données de test |
| Volumes non chiffrés | Données de test. À changer avec de vraies données |
| Sortie des instances ouverte vers Internet | Nécessaire pour installer nginx et les mises à jour |
| Bucket de l'application sans versions | Il ne contient que des fichiers de test |
| État Terraform sans verrou | Limite de cette configuration, on s'organise à une personne à la fois |
