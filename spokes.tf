## Copyright (c) 2022, Oracle and/or its affiliates. 
## All rights reserved. The Universal Permissive License (UPL), Version 1.0 as shown at http://oss.oracle.com/licenses/upl

locals {
  spoke_subnets = flatten([
    for spoke_key, spoke in var.spoke_vcns : [
      for subnet_key, subnet in spoke.subnets : {
        spoke_key                  = spoke_key
        subnet_key                 = subnet_key
        spoke_id                   = oci_core_vcn.spokes[spoke_key].id
        cidr_block                 = subnet.cidr_block
        display_name               = subnet.subnet_display_name
        prohibit_internet_ingress  = subnet.subnet_prohibit_internet_ingress
        prohibit_public_ip_on_vnic = subnet.subnet_prohibit_public_ip_on_vnic
      }
    ]
  ])
}

resource "oci_core_vcn" "spokes" {
  for_each       = var.spoke_vcns
  cidr_block     = each.value.spoke_cidr_block
  dns_label      = each.value.spoke_dns_label
  compartment_id = var.network_compartment_id
  display_name   = each.value.spoke_display_name
}

#Default route table spoke01
resource "oci_core_default_route_table" "spoke_default_route_tables" {
  for_each                   = var.spoke_vcns
  manage_default_resource_id = oci_core_vcn.spokes[each.key].default_route_table_id
  route_rules {
    network_entity_id = oci_core_drg.drg.id
    destination       = "0.0.0.0/0"
    destination_type  = "CIDR_BLOCK"
  }
}

resource "oci_core_subnet" "spoke_subnets" {
  for_each = tomap({
    for subnet in local.spoke_subnets : "${subnet.spoke_key}.${subnet.subnet_key}" => subnet
  })
  cidr_block                 = each.value.cidr_block
  compartment_id             = var.network_compartment_id
  vcn_id                     = oci_core_vcn.spokes[each.value.spoke_key].id
  display_name               = each.value.display_name
  prohibit_internet_ingress  = each.value.prohibit_internet_ingress
  prohibit_public_ip_on_vnic = each.value.prohibit_public_ip_on_vnic
}
