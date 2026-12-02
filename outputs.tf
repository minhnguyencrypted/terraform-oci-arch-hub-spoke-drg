## Copyright (c) 2022, Oracle and/or its affiliates. 
## All rights reserved. The Universal Permissive License (UPL), Version 1.0 as shown at http://oss.oracle.com/licenses/upl

output "hub_vcn_id" {
  description = "OCID of the Hub VCN"
  value       = oci_core_vcn.hub.id
}

output "spoke_vcn_ids" {
  description = "Map of OCIDs of the Spoke VCNs"
  value       = { for key in keys(var.spoke_vcns) : key => oci_core_vcn.spokes[key].id }
}
