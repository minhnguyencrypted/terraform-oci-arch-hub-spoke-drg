## Copyright (c) 2022, Oracle and/or its affiliates. 
## All rights reserved. The Universal Permissive License (UPL), Version 1.0 as shown at http://oss.oracle.com/licenses/upl

variable "hub_igw_display_name" {
  description = "Display name for the Hub Internet Gateway"
  type        = string
}

data "oci_core_services" "all_sin_services" {}

resource "oci_core_vcn" "hub" {
  cidr_block     = var.hub_cidr_block
  dns_label      = var.hub_dns_label
  compartment_id = var.network_compartment_id
  display_name   = var.hub_display_name
}

resource "oci_core_internet_gateway" "hub_igw" {
  compartment_id = var.network_compartment_id
  vcn_id         = oci_core_vcn.hub.id

  display_name = var.hub_igw_display_name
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
  dns_label                  = each.value.subnet_dns_label
  prohibit_internet_ingress  = each.value.subnet_prohibit_internet_ingress
  prohibit_public_ip_on_vnic = each.value.subnet_prohibit_public_ip_on_vnic
}

#Default route table Hub
resource "oci_core_default_route_table" "hub_default_route_table" {
  manage_default_resource_id = oci_core_vcn.hub.default_route_table_id
  route_rules {
    network_entity_id = oci_core_nat_gateway.hub_natgw.id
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

# Default security list for Hub VCN
resource "oci_core_default_security_list" "hub_default_security_lists" {
  #Required
  compartment_id             = var.network_compartment_id
  manage_default_resource_id = oci_core_vcn.hub.default_security_list_id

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

# Hub Service Gateway 
resource "oci_core_service_gateway" "hub_service_gateway" {
  compartment_id = var.network_compartment_id
  services {
    #Required
    service_id = data.oci_core_services.all_sin_services.services[0].id
  }
  vcn_id       = oci_core_vcn.hub.id
  display_name = "hub-service-gateway"
}
