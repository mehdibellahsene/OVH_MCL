# Code Terraform

Les commandes pour déployer et détruire sont dans le [README principal](../README.md).

| Fichier | Contenu |
| --- | --- |
| `versions.tf`, `providers.tf` | Versions de Terraform et des deux providers, état distant S3 |
| `variables.tf` | Réglages : préfixe, région, nombre et modèle d'instances, taille des volumes |
| `network.tf` | Réseau privé, sous-réseau et gateway |
| `security.tf` | Groupe de sécurité des instances |
| `compute.tf`, `cloud-init.yaml.tftpl` | Instances, volumes de données, installation de nginx au démarrage |
| `loadbalancer.tf` | Load balancer, contrôle de santé et IP flottante |
| `storage.tf` | Bucket de l'application, son utilisateur et sa politique |
| `outputs.tf` | Adresse de l'application, adresses privées, accès S3 |
| `bootstrap/` | Bucket de l'état distant et ses clés, à appliquer une seule fois |
| `*.example` | Modèles des fichiers à créer chez soi, ignorés par Git |
