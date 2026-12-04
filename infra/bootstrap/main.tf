# Bootstrap : crée le bucket de l'état Terraform distant et des clés S3 dédiées.
# À lancer UNE fois par groupe, avec un état local (conservé hors Git, à ne pas perdre).
terraform {
  required_version = ">= 1.6"
  required_providers {
    ovh = {
      source  = "ovh/ovh"
      version = "~> 2.26"
    }
  }
}

provider "ovh" {}

variable "ovh_project_id" {
  description = "Identifiant du projet Public Cloud."
  type        = string
}

variable "prefix" {
  description = "Préfixe du groupe."
  type        = string
}

variable "s3_region" {
  description = "Région S3 (ex. GRA)."
  type        = string
  default     = "GRA"
}

resource "ovh_cloud_storage_object_bucket" "tfstate" {
  service_name = var.ovh_project_id
  region       = var.s3_region
  name         = "${var.prefix}-tfstate-${substr(var.ovh_project_id, 0, 8)}"
  versioning   = { status = "ENABLED" }   # garde l'historique des états
  encryption   = { algorithm = "AES256" } # l'état contient des secrets
}

resource "ovh_cloud_project_user" "tfstate" {
  service_name = var.ovh_project_id
  description  = "${var.prefix} : accès à l'état Terraform"
  role_name    = "objectstore_operator"
}

resource "ovh_cloud_project_user_s3_credential" "tfstate" {
  service_name = var.ovh_project_id
  user_id      = ovh_cloud_project_user.tfstate.id
}

# Moindre privilège : cet utilisateur n'accède qu'au bucket de l'état.
# OVHcloud ne connaît pas s3:GetObjectVersion ni s3:DeleteObjectVersion (API : 400 BadRequest).
resource "ovh_cloud_project_user_s3_policy" "tfstate" {
  service_name = var.ovh_project_id
  user_id      = ovh_cloud_project_user.tfstate.id
  policy = jsonencode({
    Statement = [{
      Sid    = "TfstateOnly"
      Effect = "Allow"
      Action = [
        "s3:GetBucketLocation",
        "s3:ListBucket",
        "s3:GetObject",
        "s3:PutObject",
        "s3:DeleteObject",
        "s3:AbortMultipartUpload",
        "s3:ListMultipartUploadParts",
        "s3:ListBucketVersions",
      ]
      Resource = [
        "arn:aws:s3:::${ovh_cloud_storage_object_bucket.tfstate.name}",
        "arn:aws:s3:::${ovh_cloud_storage_object_bucket.tfstate.name}/*",
      ]
    }]
  })
}

output "bucket" {
  value = ovh_cloud_storage_object_bucket.tfstate.name
}

output "aws_access_key_id" {
  value = ovh_cloud_project_user_s3_credential.tfstate.access_key_id
}

output "aws_secret_access_key" {
  value     = ovh_cloud_project_user_s3_credential.tfstate.secret_access_key
  sensitive = true
}
