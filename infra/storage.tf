# Bucket S3 des fichiers de l'application. Les noms sont globaux chez OVHcloud :
# le début de l'identifiant du projet évite les collisions.
resource "ovh_cloud_storage_object_bucket" "assets" {
  service_name = var.ovh_project_id
  region       = var.s3_region
  name         = "${var.prefix}-assets-${substr(var.ovh_project_id, 0, 8)}"
  encryption   = { algorithm = "AES256" }
}

# Utilisateur réservé à l'application, avec ses propres clés S3.
resource "ovh_cloud_project_user" "assets" {
  service_name = var.ovh_project_id
  description  = "${var.prefix} : bucket des fichiers de l'application"
  role_name    = "objectstore_operator"
}

resource "ovh_cloud_project_user_s3_credential" "assets" {
  service_name = var.ovh_project_id
  user_id      = ovh_cloud_project_user.assets.id
}

# Moindre privilège : lecture et écriture dans ce bucket, rien ailleurs.
resource "ovh_cloud_project_user_s3_policy" "assets" {
  service_name = var.ovh_project_id
  user_id      = ovh_cloud_project_user.assets.id
  policy = jsonencode({
    Statement = [{
      Sid    = "AssetsOnly"
      Effect = "Allow"
      Action = [
        "s3:GetBucketLocation",
        "s3:ListBucket",
        "s3:GetObject",
        "s3:PutObject",
        "s3:DeleteObject",
        "s3:AbortMultipartUpload",
        "s3:ListMultipartUploadParts",
      ]
      Resource = [
        "arn:aws:s3:::${ovh_cloud_storage_object_bucket.assets.name}",
        "arn:aws:s3:::${ovh_cloud_storage_object_bucket.assets.name}/*",
      ]
    }]
  })
}
