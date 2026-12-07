variable "display_name" {
  type = string
}

variable "compartment_id" {
  type = string
}

variable "vcn_id" {
  type = string
}

variable "nsg_rules" {
  type = list(object({
    direction        = string
    protocol         = string
    description      = string
    destination      = optional(string, null)
    destination_type = optional(string, null)
    source           = optional(string, null)
    source_type      = optional(string, null)
    icmp_options = optional(object({
      type = string
      code = string
    }))
    port_ranges = optional(object({
      destination_range = optional(object({
        max = string
        min = string
      }), null)
      source_range = optional(object({
        max = string
        min = string
      }), null)
    }), null)
    }
  ))
}

variable "tags" {
  description = "Maps of tags for the NSG"
  type        = map(string)
  default     = {}
}
