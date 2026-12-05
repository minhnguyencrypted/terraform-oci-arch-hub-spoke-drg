## Copyright (c) 2022, Oracle and/or its affiliates. 
## All rights reserved. The Universal Permissive License (UPL), Version 1.0 as shown at http://oss.oracle.com/licenses/upl

output "hub_vcn_id" {
  description = "OCID of the Hub VCN"
  value       = oci_core_vcn.hub.id
}

output "hub_subnet_ids" {
  description = "Map of OCIDs of the Hub VCN's subnets"
  value       = { for key in keys(var.hub_subnets) : key => oci_core_subnet.hub_subnets[key].id }
}

output "spoke_vcn_ids" {
  description = "Map of OCIDs of the Spoke VCNs"
  value       = { for key in keys(var.spoke_vcns) : key => oci_core_vcn.spokes[key].id }
}

output "spoke_subnet_ids" {
  description = "Map of OCIDs of the subnets configured in spokes"
  value = {
    for spoke_key, spoke in var.spoke_vcns :
    spoke_key => {
      for subnet_key in keys(spoke.spoke_subnets) :
      subnet_key => oci_core_subnet.spoke_subnets["${spoke_key}.${subnet_key}"].id
    }
  }
}

output "service_cidr_block" {
  description = "CIDR Block of the OCI Service Gateway service"
  value       = data.oci_core_services.all_sin_services.services[0].cidr_block
}
