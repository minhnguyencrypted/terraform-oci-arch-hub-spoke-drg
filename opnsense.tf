data "oci_identity_availability_domains" "these" {
  compartment_id = var.tenancy_id
}

variable "opnsense_instance_shape" {
  description = "The shape (machine type) for the instance"
  type        = string
}

variable "opnsense_instance_shape_ocpus_baseline" {
  description = <<-EOT
    Baseline  OCPU utilisation for burstable instance
    Available values:
      - BASELINE_1_8: baseline usage is 12.5% of an OCPU
      - BASELINE_1_2: baseline usage is 50% of an OCPU
      - BASELINE_1_1: baseline usage is an entire OCPU
  EOT
  type        = string
  default     = null
}

variable "opnsense_instance_shape_ocpus" {
  description = "Number of OCPUS for the OPNSense instance"
  type        = number
}

variable "opnsense_instance_shape_memory_in_gbs" {
  description = "Memory size in GB for the OPNSense instance"
  type        = number
}

variable "opnsense_instance_display_name" {
  description = "A human-readable name for the OPNSense instance"
  type        = string
}

variable "opnsense_instance_image_id" {
  description = "OCID of the OPNSense custom image"
  type        = string
}

variable "opnsense_private_ip" {
  description = "Private IP for the OPNsense instance, used as central hop for the Hub & Spoke topology"
  type        = string
}

variable "opnsense_public_subnet_private_ip" {
  description = "Private IP for the OPNsense instance's VNIC in public subnet"
  type        = string
}

resource "oci_core_instance" "opnsense" {
  compartment_id      = var.network_compartment_id
  availability_domain = data.oci_identity_availability_domains.these.availability_domains[0].name
  shape               = var.opnsense_instance_shape
  display_name        = var.opnsense_instance_display_name

  shape_config {
    baseline_ocpu_utilization = var.opnsense_instance_shape_ocpus_baseline
    ocpus                     = var.opnsense_instance_shape_ocpus
    memory_in_gbs             = var.opnsense_instance_shape_memory_in_gbs
  }

  source_details {
    source_type             = "image"
    source_id               = var.opnsense_instance_image_id
    boot_volume_size_in_gbs = 50
    boot_volume_vpus_per_gb = 10
  }

  create_vnic_details {
    subnet_id              = oci_core_subnet.hub_subnets["private"].id
    assign_public_ip       = false
    private_ip             = var.opnsense_private_ip
    display_name           = "${var.opnsense_instance_display_name}-private-vnic"
    skip_source_dest_check = true
    hostname_label         = "opnsense-fw"
    nsg_ids                = [module.hub_opnsense_private_nsg.nsg_id]
  }
}

# Public VNIC
resource "oci_core_vnic_attachment" "opnsense_public_vnic" {
  instance_id  = oci_core_instance.opnsense.id
  display_name = "${var.opnsense_instance_display_name}-public-vnic"
  create_vnic_details {
    subnet_id        = oci_core_subnet.hub_subnets["public"].id
    assign_public_ip = true
    private_ip       = var.opnsense_public_subnet_private_ip
    display_name     = "${var.opnsense_instance_display_name}-public-vnic"
    hostname_label   = "opnsense-fw"
    nsg_ids          = [module.hub_opnsense_public_nsg.nsg_id]
  }
}

# Outputs 
output "opnsense_instance_id" {
  description = "OCID of the OPNsense instance"
  value       = oci_core_instance.opnsense.id
}
