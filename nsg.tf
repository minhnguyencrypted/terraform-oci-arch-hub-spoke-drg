variable "opnsense_private_nsg_display_name" {
  description = "Display name for the Private OPNsense NSG"
  type        = string
}

variable "opnsense_public_nsg_display_name" {
  description = "Display name for the Public OPNsense NSG"
  type        = string
}

variable "wireguard_cidr_blocks" {
  description = "Maps of CIDR Blocks used by WireGuard instances on OPNsense"
  type        = map(string)
  default     = {}
}

# NSG for OPNsense private VNIC
module "hub_opnsense_private_nsg" {
  source         = "./modules/nsg"
  display_name   = var.opnsense_private_nsg_display_name
  compartment_id = var.network_compartment_id
  vcn_id         = oci_core_vcn.hub.id
  nsg_rules = [
    {
      description = "Allow HTTPS ingress from Bastion subnet"
      direction   = "INGRESS"
      source      = "${oci_bastion_bastion.bastion.private_endpoint_ip_address}/32"
      source_type = "CIDR_BLOCK"
      protocol    = "6"
      port_ranges = {
        destination_range = {
          min = 443
          max = 443
        }
      }
    },
  ]
}

# NSG for OPNsense public VNIC
module "hub_opnsense_public_nsg" {
  source = "./modules/nsg"

  display_name   = var.opnsense_public_nsg_display_name
  compartment_id = var.network_compartment_id
  vcn_id         = oci_core_vcn.hub.id
  nsg_rules = [
    {
      description = "Allow WireGuard ingress from any for dev WireGuard instance"
      direction   = "INGRESS"
      source      = "0.0.0.0/0"
      source_type = "CIDR_BLOCK"
      protocol    = "17"
      port_ranges = {
        destination_range = {
          min = 51820
          max = 51820
        }
      }
    },
    {
      description = "Allow WireGuard ingress from any for prod WireGuard instance"
      direction   = "INGRESS"
      source      = "0.0.0.0/0"
      source_type = "CIDR_BLOCK"
      protocol    = "17"
      port_ranges = {
        destination_range = {
          min = 51821
          max = 51821
        }
      }
    }
  ]
}

# NSG for Hub DNS Resolver endpoints
module "hub_dns_resolver_nsg" {
  source = "./modules/nsg"

  display_name   = "hub-dns-resolver-nsg"
  compartment_id = var.network_compartment_id
  vcn_id         = oci_core_vcn.hub.id
  nsg_rules = concat([{
    description = "Allow ingress DNS queries from inside the VCN itself"
    direction   = "INGRESS"
    source      = var.hub_cidr_block
    source_type = "CIDR_BLOCK"
    protocol    = "17"
    port_ranges = {
      destination_range = {
        min = 53
        max = 53
      }
    } }], [
    for k, v in var.spoke_vcns : {
      description = "Allow ingress DNS queries forwarded from ${k} VCN's resolver forwarder"
      direction   = "INGRESS"
      source      = "${v.spoke_dns_resolver_endpoints.forwarder}/32"
      source_type = "CIDR_BLOCK"
      protocol    = "17"
      port_ranges = {
        destination_range = {
          min = 53
          max = 53
        }
      }
    }
    ], [
    for k, v in var.spoke_vcns : {
      description      = "Allow egress DNS queries forwarded to ${k} VCN's resolver listener"
      direction        = "EGRESS"
      destination      = "${v.spoke_dns_resolver_endpoints.forwarder}/32"
      destination_type = "CIDR_BLOCK"
      protocol         = "17"
      port_ranges = {
        destination_range = {
          min = 53
          max = 53
        }
      }
    }
    ], [
    for k, v in var.wireguard_cidr_blocks : {
      description = "Allow ingress DNS queries from ${k} WireGuard instance"
      direction   = "INGRESS"
      source      = v
      source_type = "CIDR_BLOCK"
      protocol    = "17"
      port_ranges = {
        destination_range = {
          min = 53
          max = 53
        }
      }
    }
  ])
}

# NSG for Spoke Resolver endpoints
module "spoke_dns_resolver_nsg" {
  source   = "./modules/nsg"
  for_each = var.spoke_vcns

  display_name   = "${each.key}-dns-resolver-nsg"
  compartment_id = var.network_compartment_id
  vcn_id         = oci_core_vcn.spokes[each.key].id
  nsg_rules = [
    {
      description = "Allow ingress DNS queries forwarded from Hub VCN's resolver forwarder"
      direction   = "INGRESS"
      source      = "${var.hub_dns_resolver_endpoints.forwarder}/32"
      source_type = "CIDR_BLOCK"
      protocol    = "17"
      port_ranges = {
        destination_range = {
          min = 53
          max = 53
        }
      }
    },
    {
      description      = "Allow egress DNS queries forwarded to Hub VCN's resolver listener"
      direction        = "EGRESS"
      destination      = "${var.hub_dns_resolver_endpoints.listener}/32"
      destination_type = "CIDR_BLOCK"
      protocol         = "17"
      port_ranges = {
        destination_range = {
          min = 53
          max = 53
        }
      }
    },
    {
      description = "Allow ingress DNS queries from inside the VCN itself"
      direction   = "INGRESS"
      source      = var.spoke_vcns[each.key].spoke_cidr_block
      source_type = "CIDR_BLOCK"
      protocol    = "17"
      port_ranges = {
        destination_range = {
          min = 53
          max = 53
        }
      }
    }
  ]
}
