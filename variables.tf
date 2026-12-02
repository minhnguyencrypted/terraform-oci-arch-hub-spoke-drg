## Copyright © 2020, Oracle and/or its affiliates. 
## All rights reserved. The Universal Permissive License (UPL), Version 1.0 as shown at http://oss.oracle.com/licenses/upl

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
}

# Spoke VCNs
variable "spoke_vcns" {
  description = "Map of Spoke VCN configurations"
  type = map(object({
    spoke_display_name = string
    spoke_cidr_block   = string
    spoke_dns_label    = string
    spoke_subnets = map(object({
      subnet_display_name               = string
      subnet_cidr_block                 = string
      subnet_dns_label                  = string
      subnet_prohibit_internet_ingress  = optional(bool, true)
      subnet_prohibit_public_ip_on_vnic = optional(bool, true)
    }))
  }))
}

variable "instance_os" {
  description = "Operating system for compute instances"
  default     = "Oracle Linux"
}

variable "linux_os_version" {
  description = "Operating system version for all Linux instances"
  #  default     = "7.9"
  default = "8"
}

variable "InstanceShape" {
  default = "VM.Standard.E3.Flex"
}

variable "InstanceFlexShapeOCPUS" {
  default = 1
}

variable "InstanceFlexShapeMemory" {
  default = 10
}

variable "ssh_public_key" {
  default = ""
}

variable "deploy_spoke01_instance" {
  default = false
}

variable "InstanceShapeSpoke01" {
  default = "VM.Standard.E3.Flex"
}

variable "InstanceFlexShapeOCPUSSpoke01" {
  default = 1
}

variable "InstanceFlexShapeMemorySpoke01" {
  default = 10
}

variable "deploy_spoke02_instance" {
  default = false
}

variable "InstanceShapeSpoke02" {
  default = "VM.Standard.E3.Flex"
}

variable "InstanceFlexShapeOCPUSSpoke02" {
  default = 1
}

variable "InstanceFlexShapeMemorySpoke02" {
  default = 10
}

# Dictionary Locals
locals {
  compute_flexible_shapes = [
    "VM.Standard.E3.Flex",
    "VM.Standard.E4.Flex"
  ]
}

# Checks if is using Flexible Compute Shapes
locals {
  is_flexible_node_shape         = contains(local.compute_flexible_shapes, var.InstanceShape)
  is_flexible_node_shape_spoke01 = contains(local.compute_flexible_shapes, var.InstanceShapeSpoke01)
  is_flexible_node_shape_spoke02 = contains(local.compute_flexible_shapes, var.InstanceShapeSpoke02)
}
