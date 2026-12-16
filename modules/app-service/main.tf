terraform {
  required_providers {
    azurerm = {
      source = "hashicorp/azurerm"
    }
  }
}

resource "azurerm_windows_web_app" "this" {
  name                = var.name
  resource_group_name = var.resource_group_name
  location            = var.location
  service_plan_id     = var.service_plan_id
  https_only          = var.https_only
  tags                = var.tags

  site_config {
    minimum_tls_version = var.minimum_tls_version
    ftps_state          = var.ftps_state
  }
}
