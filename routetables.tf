locals {
  opnsense_primary_vnic_id = one([
    for id, v in data.oci_core_vnic.opnsense_vnic_details :
    id if v.is_primary
  ])
  opnsense_primary_private_ip_id = data.oci_core_private_ips.opnsense_private_ips.private_ips[0].id
}

data "oci_core_vnic_attachments" "opnsense_vnics" {
  compartment_id = var.network_compartment_id
  instance_id    = oci_core_instance.opnsense.id
}

data "oci_core_vnic" "opnsense_vnic_details" {
  for_each = {
    for att in data.oci_core_vnic_attachments.opnsense_vnics.vnic_attachments :
    att.vnic_id => att.vnic_id
    if att.state == "ATTACHED"
  }

  vnic_id = each.value
}

// List Private IPs
data "oci_core_private_ips" "opnsense_private_ips" {
  vnic_id = local.opnsense_primary_vnic_id
}

variable "drg_spoke_route_table_display_name" {
  description = "Display name for the Spoke DRG Route table"
  type        = string
}

variable "drg_hub_route_table_display_name" {
  description = "Display name for the Hub DRG Route table"
  type        = string
}

# DRG Route table for Spoke attachments
resource "oci_core_drg_route_table" "drg_spoke_route_table" {
  drg_id       = oci_core_drg.drg.id
  display_name = var.drg_spoke_route_table_display_name
}

resource "oci_core_drg_route_table_route_rule" "drg_spoke_rt_rule" {
  #Required
  drg_route_table_id         = oci_core_drg_route_table.drg_spoke_route_table.id
  destination                = "0.0.0.0/0"
  destination_type           = "CIDR_BLOCK"
  next_hop_drg_attachment_id = oci_core_drg_attachment.hub_attachment.id
}

# DRG Route table for Hub attachment
resource "oci_core_drg_route_table" "drg_hub_route_table" {
  drg_id                           = oci_core_drg.drg.id
  display_name                     = var.drg_hub_route_table_display_name
  import_drg_route_distribution_id = oci_core_drg_route_distribution.drg_spoke_route_distribution.id

}

# Hub private private route table
resource "oci_core_route_table" "hub_private_subnet_route_table" {
  compartment_id = var.network_compartment_id
  vcn_id         = oci_core_vcn.hub.id
  display_name   = "hub-private-subnet-route-table"
  route_rules {
    network_entity_id = oci_core_nat_gateway.hub_natgw.id
    description       = "Default route via Internet Gateway"
    destination       = "0.0.0.0/0"
    destination_type  = "CIDR_BLOCK"
  }
  route_rules {
    network_entity_id = oci_core_service_gateway.hub_service_gateway.id
    description       = "Service route via Service gateway"
    destination       = data.oci_core_services.all_sin_services.services[0].cidr_block
    destination_type  = "SERVICE_CIDR_BLOCK"
  }
  dynamic "route_rules" {
    for_each = var.spoke_vcns
    iterator = spoke
    content {
      network_entity_id = oci_core_drg.drg.id
      destination       = oci_core_vcn.spokes[spoke.key].cidr_block
      destination_type  = "CIDR_BLOCK"
      description       = "Route rule to ${spoke.value.spoke_display_name} Spoke VCN via DRG"
    }
  }
}

# Hub public public route table
resource "oci_core_route_table" "hub_public_subnet_route_table" {
  compartment_id = var.network_compartment_id
  vcn_id         = oci_core_vcn.hub.id
  display_name   = "hub-public-subnet-route-table"
  route_rules {
    network_entity_id = oci_core_internet_gateway.hub_igw.id
    description       = "Default route via Internet Gateway"
    destination       = "0.0.0.0/0"
    destination_type  = "CIDR_BLOCK"
  }
  dynamic "route_rules" {
    for_each = var.spoke_vcns
    iterator = spoke
    content {
      network_entity_id = local.opnsense_primary_private_ip_id
      destination       = oci_core_vcn.spokes[spoke.key].cidr_block
      destination_type  = "CIDR_BLOCK"
      description       = "Route rule to ${spoke.value.spoke_display_name} Spoke VCN via OPNsense Firewall"
    }
  }
}

resource "oci_core_route_table_attachment" "public_subnet_route_table_attachment" {
  subnet_id      = oci_core_subnet.hub_subnets["public"].id
  route_table_id = oci_core_route_table.hub_public_subnet_route_table.id
}

# Hub VCN Route table for DRG attachment
resource "oci_core_route_table" "hub_route_table_drg_attachment" {
  compartment_id = var.network_compartment_id
  vcn_id         = oci_core_vcn.hub.id
  display_name   = "hub-route-table-drg-attachment"
  route_rules {
    network_entity_id = local.opnsense_primary_private_ip_id
    description       = "Default route via OPNsense Firewall"
    destination       = "0.0.0.0/0"
    destination_type  = "CIDR_BLOCK"
  }
  route_rules {
    network_entity_id = oci_core_service_gateway.hub_service_gateway.id
    description       = "Service route via Service gateway"
    destination       = data.oci_core_services.all_sin_services.services[0].cidr_block
    destination_type  = "SERVICE_CIDR_BLOCK"
  }
  dynamic "route_rules" {
    for_each = var.spoke_vcns
    iterator = spoke
    content {
      network_entity_id = local.opnsense_primary_private_ip_id
      destination       = oci_core_vcn.spokes[spoke.key].cidr_block
      destination_type  = "CIDR_BLOCK"
      description       = "Route rule to ${spoke.value.spoke_display_name} Spoke VCN via OPNsense Firewall"
    }
  }
}

#Default route table Hub
resource "oci_core_default_route_table" "hub_default_route_table" {
  manage_default_resource_id = oci_core_vcn.hub.default_route_table_id
  route_rules {
    network_entity_id = local.opnsense_primary_private_ip_id
    description       = "Default route via OPNsense Firewall"
    destination       = "0.0.0.0/0"
    destination_type  = "CIDR_BLOCK"
  }
  route_rules {
    network_entity_id = oci_core_service_gateway.hub_service_gateway.id
    description       = "Service route to Service gateway"
    destination       = data.oci_core_services.all_sin_services.services[0].cidr_block
    destination_type  = "SERVICE_CIDR_BLOCK"
  }
  dynamic "route_rules" {
    for_each = var.spoke_vcns
    iterator = spoke
    content {
      network_entity_id = oci_core_drg.drg.id
      destination       = oci_core_vcn.spokes[spoke.key].cidr_block
      destination_type  = "CIDR_BLOCK"
      description       = "Route rule to ${spoke.value.spoke_display_name} Spoke VCN"
    }
  }
}
