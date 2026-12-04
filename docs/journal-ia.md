# Journal d'usage IA

On a utilisé un seul outil pendant la J1 : Claude Code, l'assistant de code d'Anthropic, lancé par Charles dans VS Code. Il a proposé les commandes, écrit le code Terraform à compléter et rédigé les documents à partir de nos résultats. C'est nous qui avons lancé les commandes sur OVHcloud : l'assistant n'avait pas nos identifiants.

| Date | Outil | Tâche | Ce qui a été généré | Ce qui a été corrigé ou rejeté | Validation |
| --- | --- | --- | --- | --- | --- |
| 03/12/2026 | Claude Code | Installer les outils | Commandes d'installation pour Ubuntu (WSL) | Le script `install_linux.sh` proposé pour TFLint n'existait plus (erreur 404). Remplacé par l'archive officielle | `sha256sum -c`, puis `--version` de chaque outil |
| 03/12/2026 | Claude Code | Préparer le dépôt | `.gitignore` et copie des modèles de documents | Ajout de `tfplan`, absent de l'énoncé : un plan enregistré peut contenir des secrets | `git check-ignore`, `git status` |
| 03/12/2026 | Claude Code | Partie A | Commandes `openstack` adaptées à notre préfixe et à DE1 | Nous avons lancé deux fois la création du volume. Le doublon a été supprimé par son identifiant | `openstack server show`, `volume list`, `lsblk`, puis listes vides à la fin |
| 03/12/2026 | Claude Code | Fiche sujet | Brouillon écrit après lecture de l'ancien projet de Mehdi | Réécrite : trop longue, style trop artificiel, consignes du modèle restées dans le texte. La mesure de vitesse de l'ancien projet a été retirée | Relecture du groupe, validation par l'enseignant |
| 03/12/2026 | Claude Code | Groupe de sécurité (C3) | `security.tf` | `tflint --fix` écarté : il aurait supprimé des variables pas encore utilisées à ce stade | `fmt`, `validate`, `tflint`, puis `openstack security group rule list mcl-web` : une entrée, une sortie |
| 03/12/2026 | Claude Code | Instances et volumes (C4, C5) | `compute.tf` | Rien à corriger | `terraform plan` (une seule interface par instance), journal de console, volumes `in-use` |
| 03/12/2026 | Claude Code | Load balancer (C6) | `loadbalancer.tf`, `outputs.tf` | Rien à corriger. Les noms des arguments ont été vérifiés avant avec `terraform providers schema` | Membres `ONLINE`, réponses alternées entre `web-0` et `web-1` avec `curl` |
| 03/12/2026 | Claude Code | Bucket et utilisateur S3 (C6 bis) | `storage.tf`, politique limitée au bucket | Notre premier test ne prouvait pas que l'utilisateur était limité, car il n'y avait qu'un seul bucket. Refait le 04/12 avec le bucket d'état | Fichier écrit et relu, puis `AccessDenied` sur l'autre bucket |
| 04/12/2026 | Claude Code | État distant (C7) | Politique S3 dans `bootstrap/main.tf`, `backend.hcl` | L'API OVHcloud a refusé la politique (`400 BadRequest`) : `s3:GetObjectVersion` et `s3:DeleteObjectVersion` existent chez AWS, pas chez OVHcloud. Les deux actions ont été retirées. `validate` et `tflint` n'avaient rien vu. La région `gra` de l'énoncé a été remplacée par `de` | `terraform apply`, puis `terraform plan` : `No changes` après la migration |
| 04/12/2026 | Claude Code | Validation (C8) | Commandes et mise en forme de `validation.txt` | Rien à corriger dans le code. Checkov n'a pas de règle pour les ressources `ovh_*` : ce qu'il ne voit pas est listé dans le `README` | Sorties des outils dans [validation.txt](validation.txt) |
| 04/12/2026 | Claude Code | Recréer l'infra (C9) | Ordre des commandes | Rien à corriger | 24 ressources recréées en 3 min 8 s, application en ligne, puis listes vides |
| 04/12/2026 | Claude Code | Documents du rendu | `README`, `notes-cli`, `note-fournisseur`, `couts`, `hebergement`, ADR et ce journal, à partir de nos résultats | Prix d'AWS et de Scaleway recalculés à partir de leurs listes publiques. Le premier calcul pour Scaleway oubliait le disque système, facturé à part. La page HDS d'OVHcloud cite une ancienne version du référentiel : c'est signalé dans l'ADR. La liste HDS de Scaleway donnée par l'IA oubliait le load balancer et Kubernetes : complétée après lecture de la page | Prix comparés au catalogue OVHcloud, composants comparés à `terraform state list`, liens testés, page HDS de Scaleway vérifiée à la main |

## Ce qu'on en retient

- Le code généré peut passer `validate` et `tflint` et échouer quand même à l'`apply`. Ces outils ne connaissent pas les limites de l'API d'OVHcloud.
- L'assistant connaît mieux AWS qu'OVHcloud. Il faut vérifier les régions, les actions S3 et les adresses dans la documentation OVHcloud.
- Une commande ou une adresse proposée de mémoire peut ne plus exister.
