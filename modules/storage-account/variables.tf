variable "name" {
  description = "Globally unique storage account name."
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9]{3,24}$", var.name))
    error_message = "The storage account name must contain 3-24 lowercase letters and numbers."
  }
}

variable "resource_group_name" {
  description = "Name of the existing resource group."
  type        = string
}

variable "location" {
  description = "Azure region for the storage account."
  type        = string
}

variable "account_tier" {
  description = "Storage account performance tier."
  type        = string
  default     = "Standard"
}

variable "account_kind" {
  description = "Storage account kind; choose a kind compatible with the selected tier."
  type        = string
  default     = "StorageV2"
}

variable "account_replication_type" {
  description = "Storage account redundancy."
  type        = string
  default     = "LRS"

  validation {
    condition     = contains(["LRS", "ZRS", "GRS", "RAGRS", "GZRS", "RAGZRS"], var.account_replication_type)
    error_message = "The replication type must be LRS, ZRS, GRS, RAGRS, GZRS, or RAGZRS."
  }
}

variable "min_tls_version" {
  description = "Minimum TLS version for the storage account."
  type        = string
  default     = "TLS1_2"
}

variable "https_traffic_only_enabled" {
  description = "Whether to require HTTPS for storage traffic."
  type        = bool
  default     = true
}

variable "allow_nested_items_to_be_public" {
  description = "Whether containers may allow anonymous public access."
  type        = bool
  default     = false
}

variable "tags" {
  description = "Tags to apply to the storage account."
  type        = map(string)
  default     = {}
}
