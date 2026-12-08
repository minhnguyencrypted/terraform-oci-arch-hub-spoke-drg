variable "hub_bastion_name" {
  description = "Name of the Bastion instance"
  type        = string
}

variable "hub_bastion_client_cidr_block_allow_list" {
  description = "Allowed Client CIDR Blocks to access this bastion instance"
  type        = list(string)
  default     = ["0.0.0.0/0"]
}

variable "hub_bastion_dns_proxy_status" {
  description = "Enable FQDN and SOCKS5 support"
  type        = string
  default     = "ENABLED"
}

variable "hub_bastion_max_session_ttl_in_seconds" {
  description = "Maximum session TTL in seconds"
  type        = number
  default     = 10800
}

resource "oci_bastion_bastion" "bastion" {
  bastion_type     = "STANDARD"
  compartment_id   = var.network_compartment_id
  target_subnet_id = oci_core_subnet.hub_subnets["bastion"].id

  client_cidr_block_allow_list = var.hub_bastion_client_cidr_block_allow_list
  dns_proxy_status             = var.hub_bastion_dns_proxy_status
  max_session_ttl_in_seconds   = var.hub_bastion_max_session_ttl_in_seconds
  name                         = var.hub_bastion_name
}

output "hub_bastion_id" {
  description = "OCID of the bastion instance"
  value       = oci_bastion_bastion.bastion.id
}

output "hub_bastion_private_endpoint_ip_address" {
  description = "IP Address of of the bastion instance's private endpoint "
  value       = oci_bastion_bastion.bastion.private_endpoint_ip_address
}
