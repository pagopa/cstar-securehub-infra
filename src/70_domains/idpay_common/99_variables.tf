# general

variable "prefix" {
  type = string
  validation {
    condition = (
      length(var.prefix) <= 6
    )
    error_message = "Max length is 6 chars."
  }
}

variable "env" {
  type = string
}

variable "env_short" {
  type = string
  validation {
    condition = (
      length(var.env_short) == 1
    )
    error_message = "Length must be 1 chars."
  }
}

variable "domain" {
  type = string
  validation {
    condition = (
      length(var.domain) <= 12
    )
    error_message = "Max length is 12 chars."
  }
}

variable "location" {
  type        = string
  description = "One of westeurope, northeurope"
}

variable "location_short" {
  type = string
  validation {
    condition = (
      length(var.location_short) == 3
    )
    error_message = "Length must be 3 chars."
  }
  description = "One of wue, neu"
}

variable "location_weu" {
  type        = string
  description = "One of westeurope, northeurope"
}

variable "location_short_weu" {
  type = string
  validation {
    condition = (
      length(var.location_short_weu) == 3
    )
    error_message = "Length must be 3 chars."
  }
  description = "One of wue, neu"
}

#
# 🛜 Network
#

variable "dns_zone_internal_prefix" {
  type        = string
  description = "The dns subdomain."
}

variable "additional_geo_locations" {
  type = list(object({
    location          = string
    failover_priority = number
    zone_redundant    = bool
  }))
  default     = []
  description = "Specifies a list of additional geo_location resources, used to define where data should be replicated."
}

# DNS
variable "external_domain" {
  type        = string
  description = "Domain for delegation"
}

variable "dns_zone_prefix" {
  type        = string
  description = "The dns subdomain."
}

# CDN
variable "robots_indexed_paths" {
  type        = list(string)
  description = "List of cdn paths to allow robots index"
  # default     = []
}

# Single Page Applications
variable "single_page_applications_roots_dirs" {
  type        = list(string)
  description = "spa root dirs"
}

# Single Page Applications Asset register
variable "single_page_applications_asset_register_roots_dirs" {
  type        = list(string)
  description = "spa root dirs"
}

# Single Page Applications Merchants Operator
variable "single_page_applications_portal_merchants_operator_roots_dirs" {
  type        = list(string)
  description = "spa root dirs"
}

## Event hub
variable "ehns_sku_name" {
  type        = string
  description = "Defines which tier to use."
  # default     = "Basic"
}

variable "ehns_capacity" {
  type = object({
    ns_00 = number
    ns_01 = number
    ns_02 = number
    rdb   = number
  })
  description = "Specifies the Capacity / Throughput Units for a Standard SKU namespace."
}

variable "ehns_maximum_throughput_units" {
  type        = number
  description = "Specifies the maximum number of throughput units when Auto Inflate is Enabled"
  # default     = null
}

variable "ehns_auto_inflate_enabled" {
  type        = bool
  description = "Is Auto Inflate enabled for the EventHub Namespace?"
  # default     = false
}

variable "ehns_alerts_enabled" {
  type        = bool
  # default     = true
  description = "Event hub alerts enabled?"
}
variable "ehns_metric_alerts" {
  default = {}

  description = <<EOD
Map of name = criteria objects
EOD

  type = map(object({
    # criteria.*.aggregation to be one of [Average Count Minimum Maximum Total]
    aggregation = string
    metric_name = string
    description = string
    # criteria.0.operator to be one of [Equals NotEquals GreaterThan GreaterThanOrEqual LessThan LessThanOrEqual]
    operator    = string
    threshold   = number
    # Possible values are PT1M, PT5M, PT15M, PT30M and PT1H
    frequency   = string
    # Possible values are PT1M, PT5M, PT15M, PT30M, PT1H, PT6H, PT12H and P1D.
    window_size = string

    dimension = list(object(
      {
      name     = string
      operator = string
      values   = list(string)
      }
    ))
  }))
}

variable "service_bus_namespace" {
  type = object({
    sku                          = string
    capacity                     = optional(number, 0)
    premium_messaging_partitions = optional(number, 0)
  })
}

### External resources
variable "enable" {
  type = object({
    idpay = object({
      eventhub_idpay_00 = bool
      eventhub_idpay_01 = bool
      eventhub_rdb      = bool
    })
  })
  description = "Feature flags"
  default = {
    idpay = {
      eventhub_idpay_00 = false
      eventhub_idpay_01 = false
      eventhub_rdb      = false
    }
  }
}

variable "idpay_cdn_storage_account_replication_type" {
  type        = string
  description = "Which replication must use the blob storage under cdn"
}

variable "selfcare_welfare_cdn_storage_account_replication_type" {
  type        = string
  description = "Which replication must use the blob storage under cdn"
}

#
# AKS
#
variable "k8s_kube_config_path_prefix" {
  type    = string
  default = "~/.kube"
}

## Monitor
variable "law_sku" {
  type        = string
  description = "Sku of the Log Analytics Workspace"
  default     = "PerGB2018"
}

variable "law_retention_in_days" {
  type        = number
  description = "The workspace data retention in days"
  default     = 30
}

variable "law_daily_quota_gb" {
  type        = number
  description = "The workspace daily quota for ingestion in GB."
  default     = -1
}

# OneIdentity
variable "oneidentity_base_url" {
  type        = string
  default     = null
  description = "OneIdentity base Url"
}

variable "data_factory_api_base_url" {
  type        = string
  description = "Internal API for Data Factory"
}

variable "onboarding_census_retention_days" {
  type        = number
  description = "Days after which onboarding census files (CSV with fiscal codes, reports, rejected rows) are deleted"
  default     = 30

  validation {
    condition     = var.onboarding_census_retention_days >= 1
    error_message = "onboarding_census_retention_days must be >= 1."
  }
}

#
# Postgres Flexible
#
variable "idpay_pgflex_params" {
  type = object({
    enabled                                = bool
    zone                                   = number
    idh_resource_tier                      = string
    geo_replication_enabled               = bool
    pgres_flex_pgbouncer_enabled           = bool
    pgres_flex_diagnostic_settings_enabled = bool
    auto_grow_enabled                      = bool
    storage_tier                           = optional(string, null)
    outbox_publication_enabled             = optional(bool, false)
  })
  description = "Parameters to provision IDPay PostgreSQL. Enable the outbox publication only after Flyway creates the transaction_outbox table."
}

variable "enabled_cdn_multi_initiative" {
  type        = bool
  description = "Enable CDN multi-initiative"
}

variable "enabled_pari_new_routing" {
  type        = bool
  description = "Enable new PARI redirect and rewrite rules (BND-2453)"
  default     = false
}

variable "multi_initiatives" {
  description = <<-EOT
    Initiatives served by the multi-initiative CDN.
    - key: unique identifier, used in the ADF trigger names and Terraform addresses.
    - initiative_folder: unique storage/CDN folder, served as /<initiative_folder>/<spa>.
    - spas: SPAs served (utente, registro-beni, lista-punti-vendita, elenco-prodotti); empty for none.
    - exports: ADF daily exports enabled for the initiative. csv requires the Key Vault secrets used for the email notification.
    The position in the list staggers the export hours: append new initiatives at the end and do not reorder existing ones.
  EOT
  type = list(object({
    key               = string
    initiative_id     = string
    initiative_folder = string
    initiative_name   = string
    spas              = list(string)
    exports = object({
      csv = optional(object({
        kv_secret_subkey = string
        kv_secret_email  = string
      }))
      products = optional(bool, false)
      pos      = optional(bool, false)
    })
  }))
  default = []

  validation {
    condition = alltrue([
      for ini in var.multi_initiatives : alltrue([
        for spa in ini.spas : contains(["utente", "registro-beni", "lista-punti-vendita", "elenco-prodotti"], spa)
      ])
    ])
    error_message = "spas can only contain utente, registro-beni, lista-punti-vendita and elenco-prodotti."
  }

  validation {
    condition     = length(distinct([for ini in var.multi_initiatives : ini.initiative_folder])) == length(var.multi_initiatives)
    error_message = "initiative_folder must be unique across initiatives."
  }

  validation {
    condition     = length(distinct([for ini in var.multi_initiatives : ini.key])) == length(var.multi_initiatives)
    error_message = "key must be unique across initiatives."
  }
}

variable "aks_foobar_idpay_node_pool_configuration" {
  type = object({
    enabled        = optional(bool, true),
    tier           = string,
    node_count_min = number,
    node_count_max = number,
  })
}

variable "listmonk_smtp_enabled" {
  type        = bool
  description = "Publish PARI SMTP settings to the platform-managed listmonk namespace."
  default     = false
}

variable "bonus_elettrodomestici_initiative_id" {
  type        = string
  description = "Initiative ID for BONUS_ELETTRODOMESTICI in RDB initiatives_config."
}

variable "bonus_decoder_initiative_id" {
  type        = string
  description = "Initiative ID for BONUS_DECODER in RDB initiatives_config."
}
