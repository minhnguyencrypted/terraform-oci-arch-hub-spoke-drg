variable "opnsense_private_nsg_display_name" {
  description = "Display name for the Private OPNsense NSG"
  type        = string
}

variable "opnsense_public_nsg_display_name" {
  description = "Display name for the Public OPNsense NSG"
  type        = string
}

# NSG for OPNsense private VNIC
module "hub_opnsense_private_nsg" {
  source = "./modules/nsg"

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
      description = "Allow ICMP Echo ingress from any"
      direction   = "INGRESS"
      source      = "0.0.0.0/0"
      source_type = "CIDR_BLOCK"
      protocol    = "1"
      icmp_options = {
        type = "8"
      }
    },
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
