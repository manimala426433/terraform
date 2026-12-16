mock_provider "azurerm" {
  mock_resource "azurerm_service_plan" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-example/providers/Microsoft.Web/serverFarms/example-plan"
    }
  }
}

run "root_module_wiring" {
  command = apply

  variables {
    subscription_id        = "00000000-0000-0000-0000-000000000000"
    name_prefix            = "example"
    location               = "eastus"
    resource_group_name    = "rg-example"
    storage_account_count  = 4
    app_service_plan_count = 1
    app_service_count      = 2
    storage_account_settings = {
      "2" = { name = "examplestorage124", tags = { purpose = "secondary" }, account_tier = "Premium", account_kind = "BlockBlobStorage" }
      "4" = { replication_type = "GRS" }
    }
    app_service_settings = {
      "2" = { name = "example-web-app-other", tags = { purpose = "secondary" }, https_only = false, minimum_tls_version = "1.1", ftps_state = "FtpsOnly" }
    }
    app_service_plan_tags = { purpose = "plan" }
    tags                  = { environment = "test", purpose = "common" }
  }

  assert {
    condition     = output.resource_group_name == "rg-example" && length(output.storage_accounts) == 4 && length(output.app_services) == 2
    error_message = "The configuration must create the requested resource counts."
  }

  assert {
    condition     = output.storage_accounts["2"].name == "examplestorage124" && output.app_services["2"].name == "example-web-app-other"
    error_message = "Individual name overrides must be used."
  }

  assert {
    condition     = output.storage_accounts["1"].name == "example${replace(lower(terraform.workspace), "/[^a-z0-9]/", "")}st01" && output.app_services["1"].name == "example-${terraform.workspace}-app-01" && length(distinct([for account in output.storage_accounts : account.name])) == 4 && length(distinct([for app in output.app_services : app.name])) == 2
    error_message = "Generated names must follow Azure naming rules and be distinct."
  }

  assert {
    condition     = output.app_service_plan_id == "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-example/providers/Microsoft.Web/serverFarms/example-plan"
    error_message = "The root module must expose the separate App Service plan's ID."
  }
}

run "default_name_prefix" {
  command = plan

  assert {
    condition     = output.resource_group_name == "tesla-${terraform.workspace}-rg-01"
    error_message = "The default prefix must be used to generate the resource group name."
  }
}

run "reject_mismatched_environment" {
  command = plan

  variables {
    subscription_id = "00000000-0000-0000-0000-000000000000"
    name_prefix     = "example"
    location        = "eastus"
    environment     = "not-the-test-workspace"
  }

  expect_failures = [output.resource_group_name]
}

run "increasing_count_keeps_existing_names" {
  command = plan

  variables {
    subscription_id        = "00000000-0000-0000-0000-000000000000"
    name_prefix            = "example"
    location               = "eastus"
    resource_group_name    = "rg-example"
    storage_account_count  = 6
    app_service_plan_count = 1
    app_service_count      = 2
  }

  assert {
    condition     = length(output.storage_accounts) == 6 && output.storage_accounts["1"].name == run.root_module_wiring.storage_accounts["1"].name && output.app_services["1"].name == run.root_module_wiring.app_services["1"].name
    error_message = "Increasing the count must not change existing generated names."
  }
}

run "optional_services" {
  command = plan

  variables {
    subscription_id = "00000000-0000-0000-0000-000000000000"
    name_prefix     = "example"
    location        = "eastus"
  }

  assert {
    condition     = length(output.storage_accounts) == 0 && length(output.app_services) == 0 && output.app_service_plan_id == null
    error_message = "No storage accounts, plan, or web apps should be created when their counts are zero."
  }
}

run "reject_fractional_count" {
  command = plan

  variables {
    subscription_id       = "00000000-0000-0000-0000-000000000000"
    name_prefix           = "example"
    location              = "eastus"
    storage_account_count = 1.5
  }

  expect_failures = [var.storage_account_count]
}

run "reject_large_count" {
  command = plan

  variables {
    subscription_id       = "00000000-0000-0000-0000-000000000000"
    name_prefix           = "example"
    location              = "eastus"
    storage_account_count = 1025
  }

  expect_failures = [var.storage_account_count]
}

run "reject_invalid_storage_name" {
  command = plan

  module {
    source = "./modules/storage-account"
  }

  variables {
    name                = "INVALID-NAME"
    resource_group_name = "rg-example"
    location            = "eastus"
  }

  expect_failures = [var.name]
}

run "web_app_requires_plan" {
  command = plan

  variables {
    subscription_id   = "00000000-0000-0000-0000-000000000000"
    name_prefix       = "example"
    location          = "eastus"
    app_service_count = 1
  }

  expect_failures = [output.app_service_plan_id]
}

run "reject_out_of_range_override" {
  command = plan

  variables {
    subscription_id       = "00000000-0000-0000-0000-000000000000"
    name_prefix           = "example"
    location              = "eastus"
    storage_account_count = 1
    storage_account_settings = {
      "2" = { replication_type = "GRS" }
    }
  }

  expect_failures = [output.storage_accounts]
}

run "reject_duplicate_names" {
  command = plan

  variables {
    subscription_id       = "00000000-0000-0000-0000-000000000000"
    name_prefix           = "example"
    location              = "eastus"
    storage_account_count = 2
    storage_account_settings = {
      "1" = { name = "examplestorage123" }
      "2" = { name = "examplestorage123" }
    }
  }

  expect_failures = [output.storage_accounts]
}

run "reject_out_of_range_app_override" {
  command = plan

  variables {
    subscription_id        = "00000000-0000-0000-0000-000000000000"
    name_prefix            = "example"
    location               = "eastus"
    app_service_plan_count = 1
    app_service_count      = 1
    app_service_settings = {
      "2" = { name = "example-web-app" }
    }
  }

  expect_failures = [output.app_services]
}

run "resource_group_module" {
  command = plan

  module {
    source = "./modules/resource-group"
  }

  variables {
    name     = "rg-example"
    location = "eastus"
    tags     = { purpose = "group" }
  }

  assert {
    condition     = azurerm_resource_group.this.name == "rg-example" && azurerm_resource_group.this.location == "eastus" && azurerm_resource_group.this.tags["purpose"] == "group"
    error_message = "The resource group must use the supplied name, location, and tags."
  }
}

run "app_service_plan_module" {
  command = plan

  module {
    source = "./modules/app-service-plan"
  }

  variables {
    name                = "example-plan"
    resource_group_name = "rg-example"
    location            = "eastus"
  }

  assert {
    condition     = azurerm_service_plan.this.os_type == "Windows" && azurerm_service_plan.this.sku_name == "B1"
    error_message = "The default App Service plan must be Windows B1."
  }
}

run "app_service_module" {
  command = plan

  module {
    source = "./modules/app-service"
  }

  variables {
    name                = "example-web-app"
    service_plan_id     = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-example/providers/Microsoft.Web/serverFarms/example-plan"
    resource_group_name = "rg-example"
    location            = "eastus"
  }

  assert {
    condition     = azurerm_windows_web_app.this.service_plan_id == var.service_plan_id
    error_message = "The web app must use the supplied App Service plan."
  }

  assert {
    condition     = azurerm_windows_web_app.this.https_only && azurerm_windows_web_app.this.site_config[0].minimum_tls_version == "1.2" && azurerm_windows_web_app.this.site_config[0].ftps_state == "Disabled"
    error_message = "The web app must enforce HTTPS and TLS 1.2 and disable FTP/FTPS."
  }
}

run "storage_account_module_defaults" {
  command = plan

  module {
    source = "./modules/storage-account"
  }

  variables {
    name                = "examplestorage123"
    resource_group_name = "rg-example"
    location            = "eastus"
  }

  assert {
    condition     = azurerm_storage_account.this.account_tier == "Standard" && azurerm_storage_account.this.account_kind == "StorageV2" && azurerm_storage_account.this.min_tls_version == "TLS1_2" && azurerm_storage_account.this.https_traffic_only_enabled && !azurerm_storage_account.this.allow_nested_items_to_be_public
    error_message = "Storage account settings must preserve existing defaults."
  }
}

run "storage_account_module_custom_settings" {
  command = plan

  module {
    source = "./modules/storage-account"
  }

  variables {
    name                            = "examplestorage124"
    resource_group_name             = "rg-example"
    location                        = "eastus"
    account_tier                    = "Premium"
    account_kind                    = "BlockBlobStorage"
    min_tls_version                 = "TLS1_1"
    https_traffic_only_enabled      = false
    allow_nested_items_to_be_public = true
    tags                            = { purpose = "custom" }
  }

  assert {
    condition     = azurerm_storage_account.this.account_tier == "Premium" && azurerm_storage_account.this.account_kind == "BlockBlobStorage" && azurerm_storage_account.this.min_tls_version == "TLS1_1" && !azurerm_storage_account.this.https_traffic_only_enabled && azurerm_storage_account.this.allow_nested_items_to_be_public && azurerm_storage_account.this.tags["purpose"] == "custom"
    error_message = "Storage account settings must use the supplied values."
  }
}

run "app_service_module_custom_settings" {
  command = plan

  module {
    source = "./modules/app-service"
  }

  variables {
    name                = "example-web-app"
    service_plan_id     = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-example/providers/Microsoft.Web/serverFarms/example-plan"
    resource_group_name = "rg-example"
    location            = "eastus"
    https_only          = false
    minimum_tls_version = "1.1"
    ftps_state          = "FtpsOnly"
    tags                = { purpose = "custom" }
  }

  assert {
    condition     = !azurerm_windows_web_app.this.https_only && azurerm_windows_web_app.this.site_config[0].minimum_tls_version == "1.1" && azurerm_windows_web_app.this.site_config[0].ftps_state == "FtpsOnly" && azurerm_windows_web_app.this.tags["purpose"] == "custom"
    error_message = "Web app settings must use the supplied values."
  }
}
