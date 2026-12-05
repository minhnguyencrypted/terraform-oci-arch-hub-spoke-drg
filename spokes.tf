## Copyright (c) 2022, Oracle and/or its affiliates. 
## All rights reserved. The Universal Permissive License (UPL), Version 1.0 as shown at http://oss.oracle.com/licenses/upl

locals {
  spoke_subnets = flatten([
    for spoke_key, spoke in var.spoke_vcns : [
      for subnet_key, subnet in spoke.spoke_subnets : {
        spoke_key    = spoke_key
        subnet_key   = subnet_key
        spoke_id     = oci_core_vcn.spokes[spoke_key].id
        cidr_block   = subnet.subnet_cidr_block
        display_name = subnet.subnet_display_name
        dns_label    = subnet.subnet_dns_label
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

#Default route table for spokes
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
  dns_label                  = each.value.dns_label
  prohibit_internet_ingress  = true
  prohibit_public_ip_on_vnic = true
}

# Default Security List for spokes
resource "oci_core_default_security_list" "spoke_default_security_lists" {
  for_each = var.spoke_vcns
  #Required
  compartment_id             = var.network_compartment_id
  manage_default_resource_id = oci_core_vcn.spokes[each.key].default_security_list_id

  egress_security_rules {
    destination      = "0.0.0.0/0"
    destination_type = "CIDR_BLOCK"
    stateless        = false
    protocol         = "all"
    description      = "Default rule allows all egress traffic"
  }
  ingress_security_rules {
    protocol    = "1"
    source      = "0.0.0.0/0"
    source_type = "CIDR_BLOCK"
    stateless   = false
    description = "Default rule allows all ingress ICMP type 3, code 4: Destination Unreachable: Fragmentation Needed and Don't Fragment was Set"

    icmp_options {
      type = "3"
      code = "4"
    }
  }
  ingress_security_rules {
    protocol    = "1"
    source      = "0.0.0.0/0"
    source_type = "CIDR_BLOCK"
    stateless   = false
    description = "Default rule allows all ingress ICMP type 3: Destination Unreachable"
    icmp_options {
      type = "3"
    }
  }
}
