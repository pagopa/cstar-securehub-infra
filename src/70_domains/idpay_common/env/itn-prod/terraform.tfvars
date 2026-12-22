prefix             = "cstar"
env_short          = "p"
env                = "prod"
domain             = "idpay"
location           = "italynorth"
location_short     = "itn"
location_weu       = "westeurope"
location_short_weu = "weu"

listmonk_smtp_enabled = true

#
# Dns
#
dns_zone_prefix          = "cstar"
dns_zone_internal_prefix = "internal.cstar"

external_domain = "pagopa.it"

### Service bus
service_bus_namespace = {
  sku                          = "Premium"
  capacity                     = 1
  premium_messaging_partitions = 1
}

## Eventhub
ehns_sku_name = "Standard"
ehns_capacity = {
  ns_00 = 1
  ns_01 = 1
  ns_02 = 1
  rdb   = 1
}
ehns_maximum_throughput_units = 10
ehns_auto_inflate_enabled     = true
ehns_alerts_enabled           = true

### handle resource enable
enable = {
  idpay = {
    eventhub_idpay_00 = true
    eventhub_idpay_01 = true
    eventhub_rdb      = true
  }
}

### CDN
idpay_cdn_storage_account_replication_type            = "ZRS"
selfcare_welfare_cdn_storage_account_replication_type = "ZRS"
robots_indexed_paths                                  = []
single_page_applications_roots_dirs = [
  "portale-enti",
  "portale-esercenti",
  "mocks/merchant",
  "ricevute"
]

single_page_applications_asset_register_roots_dirs = [
  "registro-dei-beni"
]

single_page_applications_portal_merchants_operator_roots_dirs = [
  "portale-esercenti"
]

### Monitoring
law_sku               = "PerGB2018"
law_retention_in_days = 180
law_daily_quota_gb    = 200

### OneIdentity
oneidentity_base_url = "https://oneid.pagopa.it"
#
# DATA FACTORY API
#
data_factory_api_base_url = "https://api-io.cstar.pagopa.it/idpay-itn/df"

### CosmosDB
additional_geo_locations = [{
  location          = "germanywestcentral"
  failover_priority = 1
  zone_redundant    = false
}]

## Postgres
idpay_pgflex_params = {
  enabled                                = true
  outbox_publication_enabled             = true
  idh_resource_tier                      = "pgflex2"
  geo_replication_enabled                = false
  zone                                   = 1
  pgres_flex_pgbouncer_enabled           = true
  pgres_flex_diagnostic_settings_enabled = false
  auto_grow_enabled                      = false
  storage_tier                           = "P4"
}

enabled_cdn_multi_initiative = true
enabled_pari_new_routing     = false

export_initiatives = [
  {
    key               = "bonusdecoder"
    initiative_id     = "69e0fa95e21efa516c7b8dec"
    initiative_folder = "bonusdecoder"
    initiative_name   = "Bonus Decoder"
    kv_secret_subkey  = "apim-idpay-email-export-subkey"
    kv_secret_email   = "idpay-export-email-mimit"
  },
  {
    key               = "bonuselettrodomestici"
    initiative_id     = "68dd003ccce8c534d1da22bc"
    initiative_folder = "bonuselettrodomestici"
    initiative_name   = "Bonus Elettrodomestici"
    kv_secret_subkey  = "apim-idpay-email-export-subkey"
    kv_secret_email   = "idpay-export-email-mimit"
  }
]

aks_foobar_idpay_node_pool_configuration = {
  tier           = "Standard_D8ads"
  node_count_min = 3,
  node_count_max = 4
}

bonus_decoder_initiative_id          = "69e0fa95e21efa516c7b8dec"
bonus_elettrodomestici_initiative_id = "68dd003ccce8c534d1da22bc"

igrue_export_initiatives = [
  {
    key                      = "bonusdecoder"
    initiative_id            = "69e0fa95e21efa516c7b8dec"
    activated                = true
    frequency                = "Week"
    interval                 = 1
    week_days                = ["Monday"]
    hours                    = [2]
    minutes                  = [0]
    start_time               = "2026-12-18T00:00:00Z"
    codice_intervento        = "PSCSVILECONOM"
    codice_fonte_finanziaria = "FSC"
    codice_gestionale_spesa  = "191"
    tipo_pagamento           = "03"
    descrizione_causale      = "CONTRIBUTO DECODER"
  }
]

