locals {
  product           = "${var.prefix}-${var.env_short}"
  product_no_domain = "${var.prefix}-${var.env_short}-${var.location_short}"
  project           = "${var.prefix}-${var.env_short}-${var.location_short}-${var.domain}"
  project_core      = "${var.prefix}-${var.env_short}-${var.location_short}-core"
  project_entra     = "${var.prefix}-${var.env_short}-${var.domain}"

  # Default Domain Resource Group
  data_rg    = "${local.project}-data-rg"
  monitor_rg = "${local.project}-monitoring-rg"
  network_rg = "${local.project}-network-rg"

  # SMTP
  ses_smtp_port = 465

  #
  # 🌐 Network
  #
  vnet_legacy_core_rg     = "${local.product}-vnet-rg"
  core_network_rg         = "${local.project_core}-network-rg"
  vnet_spoke_data_rg_name = "${local.project_core}-network-rg"
  vnet_spoke_data_name    = "${local.project_core}-spoke-data-vnet"
  vnet_spoke_compute_name = "${local.project_core}-spoke-compute-vnet"

  public_dns_zone_name = "${var.dns_zone_prefix}.${var.external_domain}"

  selfare_subdomain = "selfcare"

  ########################################
  # Bonus Elettrodomestici DNS Public zone
  ########################################
  public_dns_zone_bonus_elettrodomestici = {
    zones = var.env_short != "p" ? [
      "${var.env}.bonuselettrodomestici.it",
      "${var.env}.bonuselettrodomestici.com",
      "${var.env}.bonuselettrodomestici.info",
      "${var.env}.bonuselettrodomestici.io",
      "${var.env}.bonuselettrodomestici.net",
      "${var.env}.bonuselettrodomestici.eu",
      "${var.env}.bonuselettrodomestici.pagopa.it"
      ] : [
      "bonuselettrodomestici.it",
      "bonuselettrodomestici.com",
      "bonuselettrodomestici.info",
      "bonuselettrodomestici.io",
      "bonuselettrodomestici.net",
      "bonuselettrodomestici.eu",
      "bonuselettrodomestici.pagopa.it"
    ]
  }

  ########################################
  # PARI DNS Public zone
  ########################################

  public_dns_zone_pari = "${var.env_short != "p" ? "${var.env}." : ""}pari.${var.external_domain}"
  #
  # 🔑 KeyVault
  #
  idpay_kv_name    = "${local.project}-kv"
  idpay_kv_rg_name = "${local.project}-security-rg"

  kv_core_name                = "${local.product_no_domain}-core-kv"
  kv_core_resource_group_name = "${local.product_no_domain}-core-sec-rg"
  #
  # AKS
  #
  aks_name                = "${local.product_no_domain}-${var.env}-aks"
  aks_resource_group_name = "${local.product_no_domain}-core-aks-rg"
  aks_api_url             = data.azurerm_kubernetes_cluster.aks.private_fqdn


  ### ARGOCD
  argocd_namespace    = "argocd"
  argocd_internal_url = "argocd.${var.location_short}.${var.dns_zone_internal_prefix}.${var.external_domain}"

  # 🔎 DNS
  ingress_private_load_balancer_ip = "10.10.1.250"

  # AZDO
  azdo_managed_identity_rg_name = "${var.prefix}-${var.env_short}-identity-rg"
  azdo_iac_managed_identities_read = [
    "azdo-${var.env}-${var.prefix}-iac-plan-v2",
    "azdo-${var.env}-${var.prefix}-app-plan-v2",
  ]

  azdo_iac_managed_identities_write = [
    "azdo-${var.env}-${var.prefix}-iac-deploy-v2",
    "azdo-${var.env}-${var.prefix}-app-deploy-v2"
  ]


  #
  # Monitoring
  #

  core_monitor_resource_group_name  = "${local.project_core}-monitor-rg"
  core_log_analytics_workspace_name = "${local.project_core}-law"
  core_application_insights_name    = "${local.project_core}-appinsights"

  #
  # APIM
  #
  apim_name    = "${local.product}-apim"
  apim_rg_name = "${local.product}-api-rg"

  mcshared_api_url           = "https://api-mcshared.${local.public_dns_zone_name}"
  keycloak_external_hostname = "${local.mcshared_api_url}/auth-itn"
  selfcare_issuer            = var.env == "prod" ? "https://selfcare.${var.external_domain}" : "https://${var.env}.selfcare.${var.external_domain}"

  # Data Factory
  data_factory_name    = "${local.product_no_domain}-platform-adf"
  data_factory_rg_name = "${local.product_no_domain}-platform-data-rg"
  adf_cosmosdb_linked_services = [
    azurerm_cosmosdb_mongo_database.databases["idpay-pagamenti"],
    azurerm_cosmosdb_mongo_database.databases["idpay-beneficiari"],
    azurerm_cosmosdb_mongo_database.databases["idpay-iniziative"],
    azurerm_cosmosdb_mongo_database.rdb
  ]

  # Data Explorer
  kusto_cluster_name    = "${local.product_no_domain}-platform"
  kusto_cluster_rg_name = "${local.product_no_domain}-platform-data-rg"
  kusto_database = {
    (var.domain) = {
      hot_cache_period   = "P5D"
      soft_delete_period = "P7D"
    }
  }

  # Action Group
  monitor_action_group_email_name   = "pari-alerts-email"
  monitor_alert_opsgenie_group_name = "IdpayOpsgenie"

  # Notify URL API email
  notify_url = "https://api-io.${data.azurerm_dns_zone.public_cstar.name}/idpay-itn/email-notification/export/notify"

  ad_group_rbac = flatten([
    {
      object_id    = data.azuread_group.adgroup_domain_admin.object_id
      display_name = data.azuread_group.adgroup_domain_admin.display_name
    },
    var.env_short != "p" ? [
      {
        object_id    = data.azuread_group.adgroup_domain_developers.object_id
        display_name = data.azuread_group.adgroup_domain_developers.display_name
      },
      {
        object_id    = data.azuread_group.adgroup_domain_externals.object_id
        display_name = data.azuread_group.adgroup_domain_externals.display_name
      }
      ] : [
      {
        object_id    = data.azuread_group.adgroup_domain_oncall[0].object_id
        display_name = data.azuread_group.adgroup_domain_oncall[0].display_name
      }
    ]
  ])

  # Known initiatives, regardless of enabled SPAs or exports.
  multi_initiatives = [
    for cfg in var.multi_initiatives : cfg.initiative_folder
  ]
  multi_initiatives_regex = length(local.multi_initiatives) > 0 ? join("|", local.multi_initiatives) : "a^"

  # Initiatives exposing the user SPA.
  multi_user_initiatives = [
    for cfg in var.multi_initiatives : cfg.initiative_folder
    if contains(cfg.spas, "utente")
  ]
  multi_user_initiatives_regex = length(local.multi_user_initiatives) > 0 ? join("|", local.multi_user_initiatives) : "a^"

  # Initiatives producing POS and product exports (independent of SPA availability).
  multi_pos_initiatives = [
    for cfg in var.multi_initiatives : cfg.initiative_folder
    if cfg.exports.pos
  ]
  multi_pos_initiatives_regex = length(local.multi_pos_initiatives) > 0 ? join("|", local.multi_pos_initiatives) : "a^"

  # Initiatives producing product JSON or CSV files handled by the same cache rule.
  multi_product_data_initiatives = [
    for cfg in var.multi_initiatives : cfg.initiative_folder
    if cfg.exports.products || cfg.exports.csv != null
  ]
  multi_product_data_initiatives_regex = length(local.multi_product_data_initiatives) > 0 ? join("|", local.multi_product_data_initiatives) : "a^"

  # Group initiatives by enabled SPAs to keep CDN regex compact.
  multi_spa_groups = {
    for spa_key in distinct([
      for cfg in var.multi_initiatives :
      join(",", sort(cfg.spas))
      if length(cfg.spas) > 0
    ]) :
    spa_key => [
      for cfg in var.multi_initiatives :
      cfg.initiative_folder
      if join(",", sort(cfg.spas)) == spa_key
    ]
  }

  multi_configured_spa_routes_regex = length(local.multi_spa_groups) > 0 ? join("|", [
    for spa_key, initiatives in local.multi_spa_groups :
    "(${join("|", initiatives)})/(${replace(spa_key, ",", "|")})"
  ]) : "a^"

  # Legacy rewrite also serves the user fallback; new routing handles it separately.
  multi_legacy_spa_routes_regex = "${local.multi_configured_spa_routes_regex}|bonusnotfound/utente"

  #
  # PostgreSQL
  #
  idpay_postgresql_database_name = "idpay-database"
}
