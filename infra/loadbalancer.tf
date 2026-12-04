# Load balancer public (Octavia) devant les instances web.
data "openstack_lb_flavor_v2" "small" {
  name = "small"
}

resource "openstack_lb_loadbalancer_v2" "web" {
  name          = "${var.prefix}-lb"
  flavor_id     = data.openstack_lb_flavor_v2.small.id
  vip_subnet_id = ovh_cloud_network_private_vrack_subnet.subnet.id

  # L'IP flottante ne peut être associée que si le sous-réseau est relié à la gateway.
  depends_on = [ovh_cloud_gateway.gw]
}

resource "openstack_lb_listener_v2" "http" {
  name            = "${var.prefix}-http"
  loadbalancer_id = openstack_lb_loadbalancer_v2.web.id
  protocol        = "HTTP"
  protocol_port   = 80
}

resource "openstack_lb_pool_v2" "web" {
  name        = "${var.prefix}-web"
  listener_id = openstack_lb_listener_v2.http.id
  protocol    = "HTTP"
  lb_method   = "ROUND_ROBIN"
}

resource "openstack_lb_member_v2" "web" {
  count         = var.instance_count
  name          = "${var.prefix}-web-${count.index}"
  pool_id       = openstack_lb_pool_v2.web.id
  address       = openstack_compute_instance_v2.web[count.index].access_ip_v4
  protocol_port = 80
  subnet_id     = ovh_cloud_network_private_vrack_subnet.subnet.id
}

# Une instance qui ne répond plus sur / est retirée de la répartition.
resource "openstack_lb_monitor_v2" "web" {
  name           = "${var.prefix}-web"
  pool_id        = openstack_lb_pool_v2.web.id
  type           = "HTTP"
  url_path       = "/"
  expected_codes = "200"
  delay          = 10
  timeout        = 5
  max_retries    = 3
}

# Seule adresse publique de l'infra : celle du load balancer.
resource "openstack_networking_floatingip_v2" "lb" {
  pool        = "Ext-Net"
  description = "${var.prefix}-lb"
}

resource "openstack_networking_floatingip_associate_v2" "lb" {
  floating_ip = openstack_networking_floatingip_v2.lb.address
  port_id     = openstack_lb_loadbalancer_v2.web.vip_port_id
}
