# Instances web : une seule interface, sur le réseau privé, donc pas d'IP publique.
resource "openstack_compute_instance_v2" "web" {
  count           = var.instance_count
  name            = "${var.prefix}-web-${count.index}"
  image_name      = var.image_name
  flavor_name     = var.flavor_name
  security_groups = [openstack_networking_secgroup_v2.web.name]
  user_data       = templatefile("${path.module}/cloud-init.yaml.tftpl", { prefix = var.prefix })

  network {
    uuid = ovh_cloud_network_private_vrack.net.id
  }

  # Au premier démarrage, cloud-init installe nginx : la sortie Internet doit déjà marcher.
  depends_on = [
    ovh_cloud_gateway.gw,
    openstack_networking_secgroup_rule_v2.all_out,
  ]
}

# Volumes de données : séparés du disque système, ils survivent à la suppression d'une instance.
resource "openstack_blockstorage_volume_v3" "data" {
  count       = var.instance_count
  name        = "${var.prefix}-data-${count.index}"
  description = "Donnees de ${var.prefix}-web-${count.index}"
  size        = var.volume_size
}

resource "openstack_compute_volume_attach_v2" "data" {
  count       = var.instance_count
  instance_id = openstack_compute_instance_v2.web[count.index].id
  volume_id   = openstack_blockstorage_volume_v3.data[count.index].id
}
