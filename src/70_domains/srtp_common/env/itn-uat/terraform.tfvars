# general
prefix         = "cstar"
env_short      = "u"
env            = "uat"
domain         = "srtp"
location       = "italynorth"
location_short = "itn"
cdn_location   = "westeurope"

# this is the deafult value for tenant pagopa.it
azuread_service_principal_azure_cdn_frontdoor_id = "f3b3f72f-4770-47a5-8c1e-aa298003be12"
enable_cdn                                       = true

law_daily_quota_gb = 100

# Activation database - shared throughput at database level (4000 RU)
cosmos_activation_db_autoscale_max_throughput = 20000

# RTP database - shared throughput at database level (1000 RU)
cosmos_rtp_db_autoscale_max_throughput = 15000

# Payee database - shared throughput at database level
cosmos_payee_db_autoscale_max_throughput = 1000

cosmos_otp_ttl = 3600

### Redis Cache
redis_idh_resource_tier = "basic"

### ADX
adx_db_soft_delete_period_days = 15
adx_db_hot_cache_period_days   = 5

aks_foobar_srtp_node_pool_configuration = {
  tier           = "Standard_D4ads"
  node_count_min = 1,
  node_count_max = 2,
}
