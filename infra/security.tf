# Groupe de sécurité des instances web : seul le port 80 est ouvert,
# et uniquement depuis le sous-réseau privé, où se trouve le load balancer.
resource "openstack_networking_secgroup_v2" "web" {
  name                 = "${var.prefix}-web"
  description          = "Instances web : HTTP depuis le sous-reseau prive"
  delete_default_rules = true
}

resource "openstack_networking_secgroup_rule_v2" "http_in" {
  security_group_id = openstack_networking_secgroup_v2.web.id
  description       = "HTTP depuis le load balancer"
  direction         = "ingress"
  ethertype         = "IPv4"
  protocol          = "tcp"
  port_range_min    = 80
  port_range_max    = 80
  remote_ip_prefix  = var.subnet_cidr
}

# Sortie libre : les instances installent nginx en passant par la gateway.
resource "openstack_networking_secgroup_rule_v2" "all_out" {
  security_group_id = openstack_networking_secgroup_v2.web.id
  description       = "Sortie vers Internet"
  direction         = "egress"
  ethertype         = "IPv4"
  remote_ip_prefix  = "0.0.0.0/0"
}
