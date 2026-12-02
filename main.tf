## Copyright © 2020, Oracle and/or its affiliates. 
## All rights reserved. The Universal Permissive License (UPL), Version 1.0 as shown at http://oss.oracle.com/licenses/upl

terraform {
  required_version = ">= 1.15.6"

  required_providers {
    oci = {
      source  = "oracle/oci"
      version = "9.15.0"
    }
  }
}
