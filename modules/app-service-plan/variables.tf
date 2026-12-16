variable "name" {
  description = "Name of the App Service plan."
  type        = string
}

variable "resource_group_name" {
  description = "Name of the existing resource group."
  type        = string
}

variable "location" {
  description = "Azure region for the App Service plan."
  type        = string
}

variable "sku_name" {
  description = "SKU of the Windows App Service plan."
  type        = string
  default     = "B1"
}

variable "tags" {
  description = "Tags to apply to the App Service plan."
  type        = map(string)
  default     = {}
}
