output "resource_group_name" {
  description = "Name of the resource group."
  value       = module.resource_group.name

  precondition {
    condition     = var.environment == null || var.environment == terraform.workspace
    error_message = "The selected Terraform workspace must match the environment in the variable file."
  }
}

output "storage_accounts" {
  description = "Storage account names, IDs, and blob endpoints keyed by their 1-based number."
  value = {
    for key, account in module.storage_account : key => {
      name          = account.name
      id            = account.id
      blob_endpoint = account.primary_blob_endpoint
    }
  }

  precondition {
    condition     = alltrue([for key in keys(var.storage_account_settings) : try(tonumber(key) <= var.storage_account_count, false)])
    error_message = "Every storage account settings key must be within storage_account_count."
  }

  precondition {
    condition     = length(distinct([for account in module.storage_account : account.name])) == var.storage_account_count
    error_message = "Storage account names must be unique."
  }
}

output "app_service_plan_id" {
  description = "Resource ID of the shared App Service plan, if configured."
  value       = one(module.app_service_plan[*].id)

  precondition {
    condition     = var.app_service_count == 0 || var.app_service_plan_count == 1
    error_message = "Set app_service_plan_count to 1 when creating App Service web apps."
  }
}

output "app_services" {
  description = "Web app names, IDs, and hostnames keyed by their 1-based number."
  value = {
    for key, app in module.app_service : key => {
      name             = app.name
      id               = app.id
      default_hostname = app.default_hostname
    }
  }

  precondition {
    condition     = alltrue([for key in keys(var.app_service_settings) : try(tonumber(key) <= var.app_service_count, false)])
    error_message = "Every App Service settings key must be within app_service_count."
  }

  precondition {
    condition     = length(distinct([for app in module.app_service : lower(app.name)])) == length(module.app_service)
    error_message = "App Service names must be unique."
  }
}
