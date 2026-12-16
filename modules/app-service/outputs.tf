output "id" {
  description = "Resource ID of the App Service web app."
  value       = azurerm_windows_web_app.this.id
}

output "name" {
  description = "Name of the App Service web app."
  value       = azurerm_windows_web_app.this.name
}

output "default_hostname" {
  description = "Default hostname of the App Service web app."
  value       = azurerm_windows_web_app.this.default_hostname
}

