prefix             = "cstar"
env_short          = "u"
env                = "uat"
domain             = "idpay"
location           = "italynorth"
location_short     = "itn"
location_weu       = "westeurope"
location_short_weu = "weu"

listmonk_smtp_enabled = true

#
# Dns
#
dns_zone_prefix          = "uat.cstar"
dns_zone_internal_prefix = "internal.uat.cstar"
external_domain          = "pagopa.it"

#
# Service bus
#
service_bus_namespace = {
  sku = "Standard"
}

##Eventhub
ehns_sku_name = "Standard"
ehns_capacity = {
  ns_00 = 1
  ns_01 = 1
  ns_02 = 1
  rdb   = 1
}
ehns_maximum_throughput_units = 5
ehns_auto_inflate_enabled     = true
ehns_alerts_enabled           = false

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

#Monitoring
law_sku               = "PerGB2018"
law_retention_in_days = 30
law_daily_quota_gb    = 15

#OneIdentity
oneidentity_base_url = "https://uat.oneid.pagopa.it"
#
# DATA FACTORY API
#
data_factory_api_base_url = "https://api-io.uat.cstar.pagopa.it/idpay-itn/df"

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
enabled_pari_new_routing     = true

multi_initiatives = [
  {
    key               = "bonusdecoder"
    initiative_id     = "69e0fa95e21efa516c7b8dec"
    initiative_folder = "bonusdecoder"
    initiative_name   = "Bonus Decoder"
    spas              = ["utente", "registro-beni", "lista-punti-vendita", "elenco-prodotti"]
    exports = {
      csv = {
        kv_secret_subkey = "apim-idpay-email-export-subkey"
        kv_secret_email  = "idpay-export-email-mimit"
      }
      products = true
      pos      = true
    }
  },
  {
    key               = "bonuselettrodomestici"
    initiative_id     = "68dd003ccce8c534d1da22bc"
    initiative_folder = "bonuselettrodomestici"
    initiative_name   = "Bonus Elettrodomestici"
    spas              = ["utente", "registro-beni", "lista-punti-vendita", "elenco-prodotti"]
    exports = {
      csv = {
        kv_secret_subkey = "apim-idpay-email-export-subkey"
        kv_secret_email  = "idpay-export-email-mimit"
      }
      products = true
      pos      = true
    }
  },
  {
    key               = "bonusvalore"
    initiative_id     = "6b080982eb902584cac87ba1"
    initiative_folder = "bonusvalore"
    initiative_name   = "Bonus Valore"
    spas              = ["lista-punti-vendita"]
    exports = {
      pos = true
    }
  }
]

aks_foobar_idpay_node_pool_configuration = {
  tier           = "Standard_D8ads"
  node_count_min = 2,
  node_count_max = 3
}

bonus_decoder_initiative_id          = "69e0fa95e21efa516c7b8dec"
bonus_elettrodomestici_initiative_id = "68dd003ccce8c534d1da22bc"
