variable "hub_dns_resolver_endpoints" {
  description = "Map of IP Addresses for Hub Listener and Forwarder Resolver Endpoints"
  type        = map(string)
}

data "oci_core_vcn_dns_resolver_association" "hub" {
  vcn_id = oci_core_vcn.hub.id
}

data "oci_core_vcn_dns_resolver_association" "spokes" {
  for_each = var.spoke_vcns
  vcn_id   = oci_core_vcn.spokes[each.key].id
}

# Hub DNS Endpoints
resource "oci_dns_resolver_endpoint" "hub_listener" {
  resolver_id       = data.oci_core_vcn_dns_resolver_association.hub.dns_resolver_id
  scope             = "PRIVATE"
  name              = "hub_listener_ep"
  subnet_id         = oci_core_subnet.hub_subnets["resolver"].id
  is_listening      = true
  is_forwarding     = false
  listening_address = var.hub_dns_resolver_endpoints.listener
  nsg_ids           = [module.hub_dns_resolver_nsg.nsg_id]
}

resource "oci_dns_resolver_endpoint" "hub_forwarder" {
  resolver_id        = data.oci_core_vcn_dns_resolver_association.hub.dns_resolver_id
  scope              = "PRIVATE"
  name               = "hub_forwarder_ep"
  subnet_id          = oci_core_subnet.hub_subnets["resolver"].id
  is_forwarding      = true
  is_listening       = false
  forwarding_address = var.hub_dns_resolver_endpoints.forwarder
  nsg_ids            = [module.hub_dns_resolver_nsg.nsg_id]
}

# Spoke DNS Endpoints
resource "oci_dns_resolver_endpoint" "spoke_forwarders" {
  for_each           = var.spoke_vcns
  resolver_id        = data.oci_core_vcn_dns_resolver_association.spokes[each.key].dns_resolver_id
  scope              = "PRIVATE"
  name               = "${each.key}_forwarder_ep"
  subnet_id          = oci_core_subnet.spoke_subnets["${each.key}.resolver"].id
  is_forwarding      = true
  is_listening       = false
  forwarding_address = each.value.spoke_dns_resolver_endpoints.forwarder
  nsg_ids            = [module.spoke_dns_resolver_nsg[each.key].nsg_id]
}

resource "oci_dns_resolver_endpoint" "spoke_listeners" {
  for_each = var.spoke_vcns

  resolver_id       = data.oci_core_vcn_dns_resolver_association.spokes[each.key].dns_resolver_id
  scope             = "PRIVATE"
  name              = "${each.key}_listener_ep"
  subnet_id         = oci_core_subnet.spoke_subnets["${each.key}.resolver"].id
  is_listening      = true
  is_forwarding     = false
  listening_address = each.value.spoke_dns_resolver_endpoints.listener
  nsg_ids           = [module.spoke_dns_resolver_nsg[each.key].nsg_id]
}

# Hub DNS Resolver
resource "oci_dns_resolver" "hub_resolver" {
  resolver_id = data.oci_core_vcn_dns_resolver_association.hub.dns_resolver_id
  scope       = "PRIVATE"

  dynamic "rules" {
    for_each = var.spoke_vcns
    content {
      action               = "FORWARD"
      source_endpoint_name = "hub_forwarder_ep"

      destination_addresses = [
        rules.value.spoke_dns_resolver_endpoints.listener
      ]
      qname_cover_conditions = ["${rules.value.spoke_dns_label}.oraclevcn.com"]
    }
  }
  depends_on = [oci_dns_resolver_endpoint.hub_forwarder, oci_dns_resolver_endpoint.spoke_listeners]
}

# Spoke DNS Resolver
resource "oci_dns_resolver" "spoke_resolvers" {
  for_each    = var.spoke_vcns
  resolver_id = data.oci_core_vcn_dns_resolver_association.spokes[each.key].dns_resolver_id
  scope       = "PRIVATE"

  rules {
    action               = "FORWARD"
    source_endpoint_name = "${each.key}_forwarder_ep"

    destination_addresses = [var.hub_dns_resolver_endpoints.listener]
    qname_cover_conditions = concat([
      for k, v in var.spoke_vcns : "${v.spoke_dns_label}.oraclevcn.com" if k != each.key
    ], ["${var.hub_dns_label}.oraclevcn.com"])
  }
  depends_on = [oci_dns_resolver_endpoint.spoke_listeners, oci_dns_resolver_endpoint.hub_forwarder]
}
