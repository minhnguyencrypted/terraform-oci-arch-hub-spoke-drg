<!-- BEGIN_TF_DOCS -->
<!-- This README.md is generated automatically by terraform-docs -->
<!-- Manual modifications might be overridden -->
## Requirements

| Name | Version |
|------|---------|
| <a name="requirement_oci"></a> [oci](#requirement\_oci) | ~> 7.8.0 |

## Providers

| Name | Version |
|------|---------|
| <a name="provider_oci"></a> [oci](#provider\_oci) | 7.0.0 |

## Resources

| Name | Type |
|------|------|
| [oci_core_network_security_group.this](https://registry.terraform.io/providers/oracle/oci/latest/docs/resources/core_network_security_group) | resource |
| [oci_core_network_security_group_security_rule.these](https://registry.terraform.io/providers/oracle/oci/latest/docs/resources/core_network_security_group_security_rule) | resource |

## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| <a name="input_compartment_id"></a> [compartment\_id](#input\_compartment\_id) | n/a | `string` | n/a | yes |
| <a name="input_display_name"></a> [display\_name](#input\_display\_name) | n/a | `string` | n/a | yes |
| <a name="input_nsg_rules"></a> [nsg\_rules](#input\_nsg\_rules) | n/a | <pre>list(object({<br/>    direction        = string<br/>    protocol         = string<br/>    description      = string<br/>    destination      = optional(string, null)<br/>    destination_type = optional(string, null)<br/>    source           = optional(string, null)<br/>    source_type      = optional(string, null)<br/>    icmp_options = optional(object({<br/>      type = string<br/>      code = string<br/>    }))<br/>    port_ranges = optional(object({<br/>      destination_range = optional(object({<br/>        max = string<br/>        min = string<br/>      }), null)<br/>      source_range = optional(object({<br/>        max = string<br/>        min = string<br/>      }), null)<br/>    }), null)<br/>    }<br/>  ))</pre> | n/a | yes |
| <a name="input_vcn_id"></a> [vcn\_id](#input\_vcn\_id) | n/a | `string` | n/a | yes |
| <a name="input_tags"></a> [tags](#input\_tags) | Maps of tags for the NSG | `map(string)` | `{}` | no |

## Outputs

| Name | Description |
|------|-------------|
| <a name="output_nsg_id"></a> [nsg\_id](#output\_nsg\_id) | n/a |
<!-- END_TF_DOCS -->