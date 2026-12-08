## Copyright (c) 2022, Oracle and/or its affiliates. 
## All rights reserved. The Universal Permissive License (UPL), Version 1.0 as shown at http://oss.oracle.com/licenses/upl

resource "oci_core_drg" "drg" {
  compartment_id = var.network_compartment_id
  display_name   = var.drg_display_name
}

resource "oci_core_drg_attachment" "hub_attachment" {
  drg_id             = oci_core_drg.drg.id
  vcn_id             = oci_core_vcn.hub.id
  display_name       = "drg-hub-attachment"
  drg_route_table_id = oci_core_drg_route_table.drg_hub_route_table.id
  network_details {
    route_table_id = oci_core_route_table.hub_route_table_drg_attachment.id
    type           = "VCN"
  }
}

resource "oci_core_drg_attachment" "spoke_attachments" {
  for_each           = var.spoke_vcns
  drg_id             = oci_core_drg.drg.id
  vcn_id             = oci_core_vcn.spokes[each.key].id
  display_name       = "drg-${each.key}-attachment"
  drg_route_table_id = oci_core_drg_route_table.drg_spoke_route_table.id
}

# Spoke routes distribution
resource "oci_core_drg_route_distribution" "drg_spoke_route_distribution" {
  distribution_type = "IMPORT"
  drg_id            = oci_core_drg.drg.id
  display_name      = "drg-spoke-route-distribution"
}

resource "oci_core_drg_route_distribution_statement" "drg_spoke_route_dist_statements" {
  for_each = var.spoke_vcns
  #Required
  drg_route_distribution_id = oci_core_drg_route_distribution.drg_spoke_route_distribution.id
  action                    = "ACCEPT"
  match_criteria {
    match_type        = "DRG_ATTACHMENT_ID"
    drg_attachment_id = oci_core_drg_attachment.spoke_attachments[each.key].id
  }
  priority = index(keys(var.spoke_vcns), each.key) + 10
}
