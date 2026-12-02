## Copyright (c) 2022, Oracle and/or its affiliates. 
## All rights reserved. The Universal Permissive License (UPL), Version 1.0 as shown at http://oss.oracle.com/licenses/upl

resource "oci_core_vcn" "hub" {
  cidr_block     = var.hub_cidr_block
  dns_label      = var.hub_dns_label
  compartment_id = var.network_compartment_id
  display_name   = var.hub_display_name
}

resource "oci_core_nat_gateway" "hub_natgw" {
  compartment_id = var.network_compartment_id
  vcn_id         = oci_core_vcn.hub.id

  display_name = var.hub_natgw_display_name
}

#Hub subnets
resource "oci_core_subnet" "hub_subnets" {
  for_each                   = var.hub_subnets
  cidr_block                 = each.value.subnet_cidr_block
  compartment_id             = var.network_compartment_id
  vcn_id                     = oci_core_vcn.hub.id
  display_name               = each.value.subnet_display_name
  prohibit_internet_ingress  = each.value.subnet_prohibit_internet_ingress
  prohibit_public_ip_on_vnic = each.value.subnet_prohibit_public_ip_on_vnic
}

#Default route table dmz
resource "oci_core_default_route_table" "hub_default_route_table" {
  manage_default_resource_id = oci_core_vcn.hub.default_route_table_id
  route_rules {
    network_entity_id = oci_core_nat_gateway.hub_natgw.id
    destination       = "0.0.0.0/0"
    destination_type  = "CIDR_BLOCK"
  }
  dynamic "route_rules" {
    for_each = var.spoke_vcns
    iterator = "spoke"
    content {
      network_entity_id = oci_core_drg.drg01.id
      destination       = oci_core_vcn.spokes[spoke.key].cidr_block
      destination_type  = "CIDR_BLOCK"
    }
  }
}
