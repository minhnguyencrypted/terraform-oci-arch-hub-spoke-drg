data "oci_core_vcn_dns_resolver_association" "hub" {
  vcn_id = oci_core_vcn.hub.id
}

data "oci_core_vcn_dns_resolver_association" "spokes" {
  for_each = var.spoke_vcns
  vcn_id   = oci_core_vcn.spokes[each.key].id
}

# Hub DNS Endpoints
resource "oci_dns_resolver_endpoint" "hub_listener" {
  resolver_id   = data.oci_core_vcn_dns_resolver_association.hub.dns_resolver_id
  scope         = "PRIVATE"
  name          = "hub_listener_ep"
  subnet_id     = oci_core_subnet.hub_subnets["private"].id
  is_listening  = true
  is_forwarding = false
  nsg_ids       = [module.hub_dns_resolver_nsg.nsg_id]
}

resource "oci_dns_resolver_endpoint" "hub_forwarder" {
  resolver_id   = data.oci_core_vcn_dns_resolver_association.hub.dns_resolver_id
  scope         = "PRIVATE"
  name          = "hub_forwarder_ep"
  subnet_id     = oci_core_subnet.hub_subnets["private"].id
  is_forwarding = true
  is_listening  = false
  nsg_ids       = [module.hub_dns_resolver_nsg.nsg_id]
}

# Spoke DNS Endpoints
resource "oci_dns_resolver_endpoint" "spoke_forwarders" {
  for_each      = var.spoke_vcns
  resolver_id   = data.oci_core_vcn_dns_resolver_association.spokes[each.key].dns_resolver_id
  scope         = "PRIVATE"
  name          = "${each.key}_forwarder_ep"
  subnet_id     = oci_core_subnet.spoke_subnets["${each.key}.workload"].id
  is_forwarding = true
  is_listening  = false
  nsg_ids       = [module.spoke_dns_resolver_nsg[each.key].nsg_id]
}

resource "oci_dns_resolver_endpoint" "spoke_listeners" {
  for_each = var.spoke_vcns

  resolver_id   = data.oci_core_vcn_dns_resolver_association.spokes[each.key].dns_resolver_id
  scope         = "PRIVATE"
  name          = "${each.key}_listener_ep"
  subnet_id     = oci_core_subnet.spoke_subnets["${each.key}.workload"].id
  is_listening  = true
  is_forwarding = false
  nsg_ids       = [module.spoke_dns_resolver_nsg[each.key].nsg_id]
}

# Hub DNS Resolver
resource "oci_dns_resolver" "hub_resolver" {
  resolver_id = data.oci_core_vcn_dns_resolver_association.hub.dns_resolver_id
  scope       = "PRIVATE"

  dynamic "rules" {
    for_each = var.spoke_vcns
    content {
      action               = "FORWARD"
      source_endpoint_name = oci_dns_resolver_endpoint.hub_forwarder.name
      destination_addresses = [
        oci_dns_resolver_endpoint.spoke_listeners[rules.key].listening_address
      ]
      qname_cover_conditions = ["${rules.value.spoke_dns_label}.oraclevcn.com"]
    }
  }
}

# Spoke DNS Resolver
resource "oci_dns_resolver" "spoke_resolvers" {
  for_each    = var.spoke_vcns
  resolver_id = data.oci_core_vcn_dns_resolver_association.spokes[each.key].dns_resolver_id
  scope       = "PRIVATE"

  rules {
    action               = "FORWARD"
    source_endpoint_name = oci_dns_resolver_endpoint.spoke_forwarders[each.key].name

    destination_addresses = [oci_dns_resolver_endpoint.hub_listener.listening_address]
    qname_cover_conditions = concat([
      for k, v in var.spoke_vcns : "${v.spoke_dns_label}.oraclevcn.com" if k != each.key
    ], ["${var.hub_dns_label}.oraclevcn.com"])
  }
}

output "hub_forwarder_addresses" {
  description = "IP address of Hub DNS forwarder"
  value       = oci_dns_resolver_endpoint.hub_forwarder.forwarding_address
}

output "hub_listener_addresses" {
  description = "IP address of Hub DNS listener"
  value       = oci_dns_resolver_endpoint.hub_listener.listening_address
}

output "spoke_forwarder_addresses" {
  description = "Map of IP addresses of the DNS forwarders configured in spokes"
  value       = { for k, v in oci_dns_resolver_endpoint.spoke_forwarders : k => v.forwarding_address }
}

output "spoke_listener_addresses" {
  description = "Map of IP addresses of the DNS listeners configured in spokes"
  value       = { for k, v in oci_dns_resolver_endpoint.spoke_listeners : k => v.listening_address }
}
