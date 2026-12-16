subscription_id        = "8ff629ae-caf5-4174-8818-c1f4005ad8c9" # Replace before use
environment            = "dev"
name_prefix            = "tesla"
location               = "southindia"
storage_account_count  = 2
app_service_plan_count = 1
app_service_plan_sku   = "B1"
app_service_count      = 1

storage_account_settings = {
  "1" = { replication_type = "GRS" }
  "2" = { replication_type = "LRS" }
}

tags = {
  environment = "dev"
}
