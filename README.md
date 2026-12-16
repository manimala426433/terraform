# Azure resources with Terraform

The root configuration creates one resource group and the requested number of
storage accounts and Windows web apps, with an optional shared App Service plan.

## Prerequisites

- Terraform 1.5 or later.
- An Azure subscription and permission to create resource groups, storage accounts,
  App Service plans, and web apps.
- Azure CLI authentication (`az login`), or another authentication method supported
  by the AzureRM provider.

## Environments

The `environments/` directory contains variable files for `dev`, `stage`, and
`prod`. Each is intended for the Terraform workspace of the same name, with
separate state per workspace. The configuration rejects a variable file if its
`environment` does not match the selected workspace.

Choose a name prefix, region, and resource counts in the environment file:

```hcl
name_prefix            = "tesla"
location               = "southindia"
storage_account_count  = 4
app_service_plan_count = 1
app_service_count      = 2
```

The default location is `southindia` and the default name prefix is
`tesla`; environment file values override these defaults. Always pass the
matching environment file to use its resource counts and workspace check.

One resource group is always created. Set the plan count to `1` when creating
web apps; set it to `0` to omit the plan when there are no web apps. All web apps
share the plan. The dev example creates two storage accounts with different
replication settings; stage creates four and prod creates one. The default B1
plan incurs ongoing charges. Check Azure quotas and regional availability before
applying.

Names use the project prefix, workspace, resource type, and a number: for
example, `tesla-dev-rg-01`, `tesla-dev-asp-01`, and `tesla-dev-app-01`.
Storage account names cannot contain hyphens, so they use `tesladevst01` and
`tesladevst02`. Numbers have at least two digits. The prefix must contain 3-10
lowercase letters or digits. For storage names, non-alphanumeric workspace
characters are removed and letters are lowercased; custom workspace names must
still produce a valid 3-24 character storage name. Storage account and web app
names must be globally unique; these predictable names may already be taken.
Review the plan and use a different prefix or a name override if necessary.
**Changing to this naming scheme replaces existing named resources, including
the resource group, and may delete its contents.** Review the plan before any
apply. Increasing a count adds numbered resources; decreasing it removes
the highest-numbered resources. Remove any settings for those numbers before
decreasing the count. Counts must be whole numbers from 0 to 1024; Azure quotas
may be lower.

To customize particular resources, use their 1-based numbers:

```hcl
storage_account_settings = {
  "1" = { name = "myuniquestorage123", replication_type = "GRS" }
  "2" = { tags = { purpose = "backup" } }
}

app_service_settings = {
  "1" = { name = "my-unique-web-app", tags = { purpose = "frontend" } }
}
```

The settings keys must be within the corresponding count. Omit these maps to
use defaults. You can also set `resource_group_name`, `app_service_plan_name`,
and `app_service_plan_sku` (default `B1`); names are generated if omitted.

Each resource can have its own tags. For storage accounts, the shared
App Service plan, and web apps, per-resource tags override matching keys from
the top-level `tags` map. Set `app_service_plan_tags` for the plan and
`resource_group_tags` for the resource group. Resource groups use only their
own tags.

Storage account settings can independently set `account_tier` (default
`Standard`), `account_kind` (default `StorageV2`), `replication_type`,
`min_tls_version` (default `TLS1_2`), `https_traffic_only_enabled` (default
`true`), and `allow_nested_items_to_be_public` (default `false`). Choose a
tier, kind, and redundancy combination supported by Azure; for example, Premium
requires an appropriate kind such as `BlockBlobStorage` or `FileStorage`.
Each web app's settings can independently set `https_only` (default `true`),
`minimum_tls_version` (default `1.2`), and `ftps_state` (default `Disabled`).
Changing these security defaults can permit insecure traffic or public access.

The reusable Key Vault module is available at `modules/key-vault` for consumers
that need a vault. It uses RBAC authorization, enables purge protection by
default, and retains deleted objects for 90 days. The root configuration in
this repository does not instantiate the Key Vault module.

Use the `storage_accounts` and `app_services` outputs to inspect each numbered
resource's generated name and ID.

The default subscription ID is for `Azure-AI-POC`. Each environment file
contains a placeholder subscription ID that overrides this default. Replace
the placeholder with the correct ID before planning, or override it on the
command line without changing the file. A `TF_VAR_subscription_id` environment
variable does not override the value in a `-var-file`. The pipeline overrides
the placeholder with the subscription selected by its environment's service
connection.

The backend account and state key are configured in `main.tf`. Terraform
backends cannot use input variables, so provide the environment's container
when initializing. After signing Azure CLI into the appropriate tenant and
subscription, select the matching workspace and variable file:

```sh
terraform init -backend-config="container_name=dev"
terraform workspace select dev
terraform plan -var-file=environments/dev.tfvars -var="subscription_id=YOUR-DEV-SUBSCRIPTION-ID"
```

For a new workspace, use `terraform workspace new dev` instead of `select`.
To work locally with another environment, initialize its corresponding backend
container first and select its workspace and variable file. Review plans before
applying. Avoid an automatically loaded `terraform.tfvars` file if its values
conflict with the selected environment.

## Azure DevOps pipeline

The manually started pipeline in `azure-pipelines.yml` plans and applies dev,
then plans stage and prod in turn. Stage and prod each pause for manual approval
after publishing their plan. A saved plan is applied, not regenerated. Plans
can contain sensitive information: restrict pipeline and artifact access and
retention. The validation task defaults to users with Queue builds permission;
set its `approvers` and `notifyUsers` inputs in `pipelines/environment.yml` to
the appropriate users or groups. It rejects the run after 24 hours.

Before running:

1. The pipeline is configured to use the shared `tfstateaipoc1634` storage
   account in resource group `rg-terraform-state` (South India), with separate
   private `dev`, `stage`, and `prod` containers. It is outside this
   configuration's managed resources, requires HTTPS and TLS 1.2, and disables
   public blob and shared-key access. Consider versioning, soft delete, network
   restrictions compatible with your agents, and backup policies.
2. Create Azure Resource Manager service connections named `terraform-dev`,
   `terraform-stage`, and `terraform-prod` using workload identity federation.
   Each must target its environment's subscription and tenant, have permission
   to create the requested resources, and have Storage Blob Data Contributor on
   its corresponding state container in the shared account. The service
   connections must authenticate to the same Microsoft Entra tenant as the
   state account. Authorize the pipeline to use each connection. Role
   assignments can take time to propagate.
3. Adjust `terraformDirectory` if this project is at a different path in the
   checked-out repository. Create Azure DevOps environments `terraform-dev`,
   `terraform-stage`, and `terraform-prod`, and restrict who can use them.
   Configure additional environment approvals and branch checks in Azure
   DevOps where required; checks cannot be enforced by YAML alone.
4. Create an Azure DevOps pipeline pointing at `azure-pipelines.yml` and run it
   manually. Automatic CI and PR triggers are disabled. The pipeline installs
   Terraform 1.13.2 on Microsoft-hosted Linux agents.

The backend now uses Azure Storage instead of local state. Existing local or
remote states are **not** automatically imported or migrated by the pipeline.
Back up and migrate existing state into the correct environment container and
workspace before running it, and verify the resulting plan; otherwise Terraform
may try to create duplicate resources. Never use `-reconfigure` as a substitute
for migrating state. Workspaces do not provide access isolation. Scope each
service connection's blob permissions to its own container; the shared account
is a common administrative and availability boundary for all environments.

## Notes

To run the offline module tests, use Terraform 1.7 or later and run
`terraform init -backend=false` followed by `terraform test`.

No application runtime or code is explicitly configured; configure the
appropriate Windows runtime and deploy your application separately. By default,
web apps enforce HTTPS and TLS 1.2 or newer and disable FTP/FTPS.

By default, storage accounts require HTTPS and TLS 1.2 or newer and disallow
anonymous public access to nested items. Public network endpoints and shared-key
access remain enabled; configure networking and authentication separately if
your security requirements call for tighter restrictions.
