resource "oci_core_network_security_group" "this" {
  display_name   = var.display_name
  compartment_id = var.compartment_id
  vcn_id         = var.vcn_id
  freeform_tags  = var.tags
}

resource "oci_core_network_security_group_security_rule" "these" {
  for_each                  = { for i, v in var.nsg_rules : i => v }
  network_security_group_id = oci_core_network_security_group.this.id
  protocol                  = each.value.protocol
  direction                 = each.value.direction

  description      = each.value.description
  destination      = each.value.destination
  destination_type = each.value.destination_type
  source           = each.value.source
  source_type      = each.value.source_type

  dynamic "icmp_options" {
    for_each = each.value.protocol == "1" && each.value.icmp_options != null ? [each.value.icmp_options] : []
    content {
      type = icmp_options.value.type
      code = icmp_options.value.code
    }
  }

  dynamic "tcp_options" {
    for_each = each.value.protocol == "6" && each.value.port_ranges != null ? [each.value.port_ranges] : []
    content {
      dynamic "destination_port_range" {
        for_each = tcp_options.value.destination_range != null ? [tcp_options.value.destination_range] : []
        content {
          max = destination_port_range.value.max
          min = destination_port_range.value.min
        }
      }
      dynamic "source_port_range" {
        for_each = tcp_options.value.source_range != null ? [tcp_options.value.source_range] : []
        content {
          max = source_port_range.value.max
          min = source_port_range.value.min
        }
      }
    }
  }

  dynamic "udp_options" {
    for_each = each.value.protocol == "17" && each.value.port_ranges != null ? [each.value.port_ranges] : []
    content {
      dynamic "destination_port_range" {
        for_each = udp_options.value.destination_range != null ? [udp_options.value.destination_range] : []
        content {
          max = destination_port_range.value.max
          min = destination_port_range.value.min
        }
      }
      dynamic "source_port_range" {
        for_each = udp_options.value.source_range != null ? [udp_options.value.source_range] : []
        content {
          max = source_port_range.value.max
          min = source_port_range.value.min
        }
      }
    }
  }
}
