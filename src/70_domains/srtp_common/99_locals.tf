locals {
  # General
  project           = "${var.prefix}-${var.env_short}-${var.location_short}-${var.domain}"
  project_core      = "${var.prefix}-${var.env_short}-${var.location_short}-core"
  project_no_domain = "${var.prefix}-${var.env_short}-${var.location_short}"
  product           = "${var.prefix}-${var.env_short}"
  project_entra     = "${var.prefix}-${var.env_short}-${var.domain}"

  # Default Domain Resource Group
  data_rg_name     = "${local.project}-data-rg"
  security_rg_name = "${local.project}-security-rg"
  compute_rg_name  = "${local.project}-compute-rg"
  cicd_rg_name     = "${local.project}-cicd-rg"
  identity_rg_name = "${local.project}-identity-rg"
  monitor_rg_name  = "${local.project}-monitoring-rg"


  default_resource_group_names = [
    local.data_rg_name,
    local.security_rg_name,
    local.compute_rg_name,
    local.cicd_rg_name,
    local.monitor_rg_name,
    local.identity_rg_name
  ]

  # 🛜 VNET + Subnets
  network_rg              = "${local.project_core}-network-rg"
  vnet_spoke_data_name    = "${local.project_core}-spoke-data-vnet"
  vnet_spoke_compute_name = "${local.project_core}-spoke-compute-vnet"
  vnet_legacy_core_rg     = "${local.product}-vnet-rg"

  # APIM
  apim_name    = "${local.product}-apim"
  apim_rg_name = "${local.product}-api-rg"

  # 🔐 KV
  key_vault_name    = "${local.project}-kv"
  key_vault_rg_name = "${local.project}-security-rg"

  kv_core_name                = "${local.project_no_domain}-core-kv"
  kv_core_resource_group_name = "${local.project_no_domain}-core-sec-rg"

  # 🔎 DNS
  dns_zone_name                    = "${var.env != "prod" ? "${var.env}." : ""}${var.prefix}.pagopa.it"
  dns_zone_internal                = "internal.${local.dns_zone_name}"
  ingress_private_load_balancer_ip = "10.10.1.250"
  selfcare_issuer                  = "https://${var.env != "prod" ? "${var.env}." : ""}selfcare.pagopa.it"

  repositories = concat(
    ["rtp-sender", "rtp-activator", "rtp-consumer", "rtp-registry"],
    var.env_short != "p" ? ["rtp-sender-v2"] : []
  )

  # AKS
  aks_name                = "${local.project_no_domain}-${var.env}-aks"
  aks_resource_group_name = "${local.project_no_domain}-core-aks-rg"
  aks_api_url             = data.azurerm_kubernetes_cluster.aks.private_fqdn

  # AZDO
  azdo_managed_identity_rg_name = "${var.prefix}-${var.env_short}-identity-rg"
  azdo_iac_managed_identities = toset([
    "azdo-${var.env}-${var.prefix}-iac-deploy-v2",
    "azdo-${var.env}-${var.prefix}-iac-plan-v2",
    "azdo-${var.env}-${var.prefix}-app-plan-v2",
    "azdo-${var.env}-${var.prefix}-app-deploy-v2"
  ])

  ### ARGOCD
  argocd_namespace    = "argocd"
  argocd_internal_url = "argocd.${var.location_short}.${local.dns_zone_internal}"

  # 🍀 Cosmos DB Collection
  cosmos_db = {
    rtp = {
      # Database-level throughput: RU are shared across all collections
      db_autoscale_max_throughput = var.cosmos_rtp_db_autoscale_max_throughput
      collections = {
        rtps = {
          autoscale_max_throughput          = null
          cosmos_collections_max_throughput = null
          default_ttl_seconds               = -1
          shard_key                         = "operationDispatcherKey"
          indexes = [
            {
              keys   = ["_id"]
              unique = true
            },
            {
              keys   = ["noticeNumber"]
              unique = false
            }
          ]
        }
        rtp_failed_messages = {
          autoscale_max_throughput          = null
          cosmos_collections_max_throughput = null
          default_ttl_seconds               = -1
          indexes = [
            {
              keys   = ["_id"]
              unique = true
            },
            {
              keys   = ["message.nav"]
              unique = false
            },
            {
              keys   = ["createdAt"]
              unique = false
            }
          ]
        }
      }
    }
    activation = {
      # Database-level throughput: RU are shared across all collections
      db_autoscale_max_throughput = var.cosmos_activation_db_autoscale_max_throughput
      collections = {
        activations = {
          autoscale_max_throughput          = null
          cosmos_collections_max_throughput = null
          default_ttl_seconds               = -1
          shard_key                         = "fiscalCode"
          indexes = [
            {
              keys   = ["_id"]
              unique = true
            },
            {
              keys   = ["serviceProviderDebtor", "_id"]
              unique = false
            }
          ]
        }
        deleted_activations = {
          autoscale_max_throughput          = null
          cosmos_collections_max_throughput = null
          default_ttl_seconds               = -1
          indexes = [
            {
              keys   = ["_id"]
              unique = true
            }
          ]
        }
        otps = {
          autoscale_max_throughput          = null
          cosmos_collections_max_throughput = null
          default_ttl_seconds               = var.cosmos_otp_ttl
          indexes = [
            {
              keys   = ["_id"]
              unique = true
            }
          ]
        }
        failed_takeover_notification = {
          autoscale_max_throughput          = null
          cosmos_collections_max_throughput = null
          default_ttl_seconds               = -1
          indexes = [
            {
              keys   = ["_id"]
              unique = true
            }
          ]
        }
      }
    }
    registry = {
      # Database-level throughput: RU are shared across all collections
      db_autoscale_max_throughput = var.cosmos_payee_db_autoscale_max_throughput
      collections = {
        payees = {
          autoscale_max_throughput          = null
          cosmos_collections_max_throughput = null
          default_ttl_seconds               = -1
          indexes = [
            {
              keys   = ["_id"]
              unique = true
            }
          ]
        }
        service_providers = {
          autoscale_max_throughput          = null
          cosmos_collections_max_throughput = null
          default_ttl_seconds               = -1
          indexes = [
            {
              keys   = ["_id"]
              unique = true
            },
            {
              keys   = ["tspId"]
              unique = true
            },
            {
              keys   = ["sps.id"]
              unique = false
            }
          ]
        }
        service_providers_v2 = {
          autoscale_max_throughput          = null
          cosmos_collections_max_throughput = null
          default_ttl_seconds               = -1
          indexes = [
            {
              keys   = ["_id"]
              unique = true
            },
            {
              keys   = ["tspId"]
              unique = true
            },
            {
              keys   = ["sps.id"]
              unique = false
            }
          ]
        }
        notification_webhook = {
          autoscale_max_throughput          = null
          cosmos_collections_max_throughput = null
          default_ttl_seconds               = var.env == "uat" ? 60 : -1
          indexes = [
            {
              keys   = ["_id"]
              unique = true
            }
          ]
        }

      }
    }
  }
  cosmos_collections = flatten([
    for db_name, db in local.cosmos_db : [
      for coll_name, coll in try(db.collections, {}) : {
        db_name                  = db_name
        coll_name                = coll_name
        indexes                  = coll.indexes
        shard_key                = try(coll.shard_key, null)
        autoscale_max_throughput = coll.autoscale_max_throughput
        max_throughput           = coll.cosmos_collections_max_throughput
        default_ttl_seconds      = coll.default_ttl_seconds
      }
    ]
  ])
  # Data Factory
  data_factory_name    = "${local.project_no_domain}-platform-adf"
  data_factory_rg_name = "${local.project_no_domain}-platform-data-rg"

  # Data Explorer (ADX / Kusto)
  kusto_cluster_name    = "${local.project_no_domain}-platform"
  kusto_cluster_rg_name = "${local.project_no_domain}-platform-data-rg"
  kusto_database = {
    (var.domain) = {
      hot_cache_period   = "P${var.adx_db_hot_cache_period_days}D"
      soft_delete_period = "P${var.adx_db_soft_delete_period_days}D"
    }
  }

  # Log Analytics - Active users snapshot (Logs Ingestion API)
  active_users_table          = "SrtpActiveUsers_CL"
  active_users_stream         = "Custom-${local.active_users_table}"
  active_users_retention_days = 30
  active_users_dce_name       = "${local.project}-active-users-dce"
  active_users_dcr_name       = "${local.project}-active-users-dcr"
  active_users_columns = [
    { name = "TimeGenerated", type = "datetime" },
    { name = "Psp", type = "string" },
    { name = "ActiveUsers", type = "long" },
    { name = "PipelineRunId", type = "string" },
  ]

  # Workload Identity
  rtp_sender_workload_identity_name    = "${var.domain}-${var.location_short}-workload-identity"
  rtp_sender_workload_identity_rg_name = local.aks_resource_group_name

  ad_group_rbac = flatten([
    var.env_short != "p" ? [
      {
        object_id    = data.azuread_group.adgroup_domain_admin.object_id
        display_name = data.azuread_group.adgroup_domain_admin.display_name
      },
      {
        object_id    = data.azuread_group.adgroup_domain_developers.object_id
        display_name = data.azuread_group.adgroup_domain_developers.display_name
      },
      {
        object_id    = data.azuread_group.adgroup_domain_externals.object_id
        display_name = data.azuread_group.adgroup_domain_externals.display_name
      }
    ] : [],
    var.env_short == "p" ? [
      {
        object_id    = data.azuread_group.adgroup_domain_admin.object_id
        display_name = data.azuread_group.adgroup_domain_admin.display_name
      },
      {
        object_id    = data.azuread_group.adgroup_domain_oncall[0].object_id
        display_name = data.azuread_group.adgroup_domain_oncall[0].display_name
      }
    ] : []
  ])

}
