terraform {
  required_version = ">= 1.6"

  required_providers {
    ovh = {
      source  = "ovh/ovh"
      version = "~> 2.26"
    }
    openstack = {
      source  = "terraform-provider-openstack/openstack"
      version = "~> 3.4"
    }
  }

  # État distant dans un bucket S3 d'OVHcloud (créé par bootstrap/).
  # La configuration est dans backend.hcl, ignoré par Git.
  backend "s3" {}
}
