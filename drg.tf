## Copyright (c) 2022, Oracle and/or its affiliates. 
## All rights reserved. The Universal Permissive License (UPL), Version 1.0 as shown at http://oss.oracle.com/licenses/upl

resource "oci_core_drg" "drg" {
  compartment_id = var.network_compartment_id
  display_name   = var.drg_display_name
}

resource "oci_core_drg_attachment" "hub_attachment" {
  drg_id       = oci_core_drg.drg.id
  vcn_id       = oci_core_vcn.hub.id
  display_name = "drg-hub-attachment"
}

resource "oci_core_drg_attachment" "spoke_attachments" {
  for_each     = var.spoke_vcns
  drg_id       = oci_core_drg.drg.id
  vcn_id       = oci_core_vcn.spokes[each.key].id
  display_name = "drg-${each.value.spoke_display_name}-attachment"
}
