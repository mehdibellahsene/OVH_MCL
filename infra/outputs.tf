output "network_id" {
  description = "Identifiant du réseau privé (à retrouver avec `openstack network list`)."
  value       = ovh_cloud_network_private_vrack.net.id
}

output "app_url" {
  description = "Adresse publique de l'application (IP flottante du load balancer)."
  value       = "http://${openstack_networking_floatingip_v2.lb.address}/"
}

output "instances_private_ips" {
  description = "Adresses privées des instances web."
  value       = openstack_compute_instance_v2.web[*].access_ip_v4
}

output "s3_bucket" {
  description = "Nom du bucket de l'application."
  value       = ovh_cloud_storage_object_bucket.assets.name
}

output "s3_endpoint" {
  description = "Adresse du service S3 d'OVHcloud dans la région du bucket."
  value       = "https://s3.${lower(var.s3_region)}.io.cloud.ovh.net"
}

output "s3_access_key_id" {
  description = "Clé d'accès S3 de l'utilisateur de l'application."
  value       = ovh_cloud_project_user_s3_credential.assets.access_key_id
}

output "s3_secret_access_key" {
  description = "Clé secrète S3 de l'utilisateur de l'application."
  value       = ovh_cloud_project_user_s3_credential.assets.secret_access_key
  sensitive   = true
}
