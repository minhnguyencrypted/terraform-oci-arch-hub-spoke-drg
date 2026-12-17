## Copyright © 2020, Oracle and/or its affiliates. 
## All rights reserved. The Universal Permissive License (UPL), Version 1.0 as shown at http://oss.oracle.com/licenses/upl

variable "tenancy_id" {
  description = "OCID of the tenancy"
  type        = string
}

variable "network_compartment_id" {
  description = "OCID of the compartment for Network resources"
  type        = string
}

variable "drg_display_name" {
  description = "Display name for the Hub VCN's Dynamic Routing Gateway"
  type        = string
  default     = "drg"
}

variable "hub_natgw_display_name" {
  description = "Display name for the Hub VCN's NAT Gateway"
  type        = string
  default     = "nat-gateway"
}

variable "hub_cidr_block" {
  description = "CIDR Block for the Hub VCN"
  type        = string
  default     = "10.0.0.0/16"
}
variable "hub_dns_label" {
  description = "DNS Label for the Hub VCN"
  type        = string
  default     = "hubvcn"
}

variable "hub_display_name" {
  description = "Display name for the Hub VCN"
  type        = string
  default     = "hub_vcn"
}

variable "hub_subnets" {
  description = "Map of subnets to create in Hub VCN"
  type = map(object({
    subnet_display_name               = string
    subnet_cidr_block                 = string
    subnet_dns_label                  = string
    subnet_prohibit_internet_ingress  = optional(bool, true)
    subnet_prohibit_public_ip_on_vnic = optional(bool, true)
  }))
  default = {}
}

# Spoke VCNs
variable "spoke_vcns" {
  description = "Map of Spoke VCN configurations"
  type = map(object({
    spoke_dns_resolver_endpoints = object({
      listener  = string
      forwarder = string
    })
    spoke_display_name = string
    spoke_cidr_block   = string
    spoke_dns_label    = string
    spoke_subnets = map(object({
      subnet_display_name = string
      subnet_cidr_block   = string
      subnet_dns_label    = string
    }))
  }))
  default = {}
}

