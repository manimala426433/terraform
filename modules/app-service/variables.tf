variable "name" {
  description = "Name of the Windows App Service web app."
  type        = string
}

variable "service_plan_id" {
  description = "Resource ID of the Windows App Service plan."
  type        = string
}

variable "resource_group_name" {
  description = "Name of the existing resource group."
  type        = string
}

variable "location" {
  description = "Azure region for the App Service resources."
  type        = string
}

variable "https_only" {
  description = "Whether to require HTTPS for the web app."
  type        = bool
  default     = true
}

variable "minimum_tls_version" {
  description = "Minimum TLS version for the web app."
  type        = string
  default     = "1.2"
}

variable "ftps_state" {
  description = "FTP/FTPS state for the web app."
  type        = string
  default     = "Disabled"
}

variable "tags" {
  description = "Tags to apply to the App Service web app."
  type        = map(string)
  default     = {}
}
