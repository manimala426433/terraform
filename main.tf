terraform {
  required_version = ">= 1.5.0"

  backend "azurerm" {
    storage_account_name = "tfstateaipoc1634"
    key                  = "infrastructure.tfstate"
    use_azuread_auth     = true
  }

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 4.0"
    }
  }
}

provider "azurerm" {
  features {}

  subscription_id = var.subscription_id
}

locals {
  storage_environment = replace(lower(terraform.workspace), "/[^a-z0-9]/", "")

  storage_accounts = {
    for index in range(var.storage_account_count) : tostring(index + 1) => merge(
      {
        name                            = null
        account_tier                    = "Standard"
        account_kind                    = "StorageV2"
        replication_type                = "LRS"
        min_tls_version                 = "TLS1_2"
        https_traffic_only_enabled      = true
        allow_nested_items_to_be_public = false
        tags                            = {}
      },
      try(var.storage_account_settings[tostring(index + 1)], {})
    )
  }

  app_services = {
    for index in range(var.app_service_count) : tostring(index + 1) => merge(
      {
        name                = null
        https_only          = true
        minimum_tls_version = "1.2"
        ftps_state          = "Disabled"
        tags                = {}
      },
      try(var.app_service_settings[tostring(index + 1)], {})
    )
  }
}

module "resource_group" {
  source = "./modules/resource-group"

  name     = var.resource_group_name != null ? var.resource_group_name : "${var.name_prefix}-${terraform.workspace}-rg-01"
  location = var.location
  tags     = var.resource_group_tags
}

module "storage_account" {
  source   = "./modules/storage-account"
  for_each = local.storage_accounts

  name                            = each.value.name != null ? each.value.name : "${var.name_prefix}${local.storage_environment}st${format("%02d", tonumber(each.key))}"
  resource_group_name             = module.resource_group.name
  location                        = module.resource_group.location
  account_tier                    = each.value.account_tier
  account_kind                    = each.value.account_kind
  account_replication_type        = each.value.replication_type
  min_tls_version                 = each.value.min_tls_version
  https_traffic_only_enabled      = each.value.https_traffic_only_enabled
  allow_nested_items_to_be_public = each.value.allow_nested_items_to_be_public
  tags                            = merge(var.tags, each.value.tags)
}

module "app_service_plan" {
  source = "./modules/app-service-plan"
  count  = var.app_service_plan_count

  name                = var.app_service_plan_name != null ? var.app_service_plan_name : "${var.name_prefix}-${terraform.workspace}-asp-01"
  resource_group_name = module.resource_group.name
  location            = module.resource_group.location
  sku_name            = var.app_service_plan_sku
  tags                = merge(var.tags, var.app_service_plan_tags)
}

module "app_service" {
  source   = "./modules/app-service"
  for_each = var.app_service_plan_count == 0 ? {} : local.app_services

  name                = each.value.name != null ? each.value.name : "${var.name_prefix}-${terraform.workspace}-app-${format("%02d", tonumber(each.key))}"
  service_plan_id     = one(module.app_service_plan[*].id)
  resource_group_name = module.resource_group.name
  location            = module.resource_group.location
  https_only          = each.value.https_only
  minimum_tls_version = each.value.minimum_tls_version
  ftps_state          = each.value.ftps_state
  tags                = merge(var.tags, each.value.tags)
}
