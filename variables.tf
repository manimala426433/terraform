variable "subscription_id" {
  description = "Azure subscription ID in which to create the resources."
  type        = string
  default     = "8ff629ae-caf5-4174-8818-c1f4005ad8c9"
}

variable "environment" {
  description = "Environment name; when set, it must match the selected Terraform workspace."
  type        = string
  default     = null
}

variable "name_prefix" {
  description = "Project name: lowercase letters and numbers used when generating resource names."
  type        = string
  default     = "tesla"

  validation {
    condition     = can(regex("^[a-z0-9]{3,10}$", var.name_prefix))
    error_message = "The name prefix must contain 3-10 lowercase letters and numbers."
  }
}

variable "location" {
  description = "Azure region for the resource group and its resources."
  type        = string
  default     = "southindia"
}

variable "resource_group_name" {
  description = "Optional resource group name; generated when omitted."
  type        = string
  default     = null
}

variable "resource_group_tags" {
  description = "Tags for the resource group."
  type        = map(string)
  default     = {}
}

variable "storage_account_count" {
  description = "Number of storage accounts to create."
  type        = number
  default     = 0

  validation {
    condition     = var.storage_account_count >= 0 && var.storage_account_count <= 1024 && floor(var.storage_account_count) == var.storage_account_count
    error_message = "Storage account count must be a whole number from 0 to 1024."
  }
}

variable "storage_account_settings" {
  description = "Optional settings for individual storage accounts, keyed by their 1-based number."
  type = map(object({
    name                            = optional(string)
    account_tier                    = optional(string, "Standard")
    account_kind                    = optional(string, "StorageV2")
    replication_type                = optional(string, "LRS")
    min_tls_version                 = optional(string, "TLS1_2")
    https_traffic_only_enabled      = optional(bool, true)
    allow_nested_items_to_be_public = optional(bool, false)
    tags                            = optional(map(string), {})
  }))
  default = {}

  validation {
    condition     = alltrue([for key in keys(var.storage_account_settings) : can(regex("^[1-9][0-9]*$", key))])
    error_message = "Storage account settings keys must be positive whole numbers, starting at 1."
  }
}

variable "app_service_plan_count" {
  description = "Number of shared App Service plans to create: 0 or 1."
  type        = number
  default     = 0

  validation {
    condition     = contains([0, 1], var.app_service_plan_count)
    error_message = "App Service plan count must be 0 or 1."
  }
}

variable "app_service_plan_name" {
  description = "Optional shared App Service plan name; generated when omitted."
  type        = string
  default     = null
}

variable "app_service_plan_sku" {
  description = "SKU of the shared Windows App Service plan."
  type        = string
  default     = "B1"
}

variable "app_service_plan_tags" {
  description = "Additional tags for the shared App Service plan."
  type        = map(string)
  default     = {}
}

variable "app_service_count" {
  description = "Number of Windows App Service web apps to create."
  type        = number
  default     = 0

  validation {
    condition     = var.app_service_count >= 0 && var.app_service_count <= 1024 && floor(var.app_service_count) == var.app_service_count
    error_message = "App Service count must be a whole number from 0 to 1024."
  }
}

variable "app_service_settings" {
  description = "Optional settings for individual web apps, keyed by their 1-based number."
  type = map(object({
    name                = optional(string)
    https_only          = optional(bool, true)
    minimum_tls_version = optional(string, "1.2")
    ftps_state          = optional(string, "Disabled")
    tags                = optional(map(string), {})
  }))
  default = {}

  validation {
    condition     = alltrue([for key in keys(var.app_service_settings) : can(regex("^[1-9][0-9]*$", key))])
    error_message = "App Service settings keys must be positive whole numbers, starting at 1."
  }
}

variable "tags" {
  description = "Common tags for storage accounts and App Service resources; per-resource tags override matching keys."
  type        = map(string)
  default     = {}
}
