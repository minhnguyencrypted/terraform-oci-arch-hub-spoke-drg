variable "drg_spoke_route_table_display_name" {
  description = "Display name for the Spoke DRG Route table"
  type        = string
}

variable "drg_hub_route_table_display_name" {
  description = "Display name for the Hub DRG Route table"
  type        = string
}

# DRG Route table for Spoke attachments
resource "oci_core_drg_route_table" "drg_spoke_route_table" {
  drg_id       = oci_core_drg.drg.id
  display_name = var.drg_spoke_route_table_display_name
}

resource "oci_core_drg_route_table_route_rule" "drg_spoke_rt_rule" {
  #Required
  drg_route_table_id         = oci_core_drg_route_table.drg_spoke_route_table.id
  destination                = "0.0.0.0/0"
  destination_type           = "CIDR_BLOCK"
  next_hop_drg_attachment_id = oci_core_drg_attachment.hub_attachment.id
}

# DRG Route table for Hub attachment
resource "oci_core_drg_route_table" "drg_hub_route_table" {
  drg_id                           = oci_core_drg.drg.id
  display_name                     = var.drg_hub_route_table_display_name
  import_drg_route_distribution_id = oci_core_drg_route_distribution.drg_spoke_route_distribution.id
}
