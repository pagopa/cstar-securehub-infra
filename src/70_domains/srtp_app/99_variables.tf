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
  type        = string
  description = "Environment"
}

variable "env_short" {
  type = string
  validation {
    condition = (
      length(var.env_short) <= 1
    )
    error_message = "Max length is 1 chars."
  }
}

variable "location" {
  type = string
}

variable "location_short" {
  type        = string
  description = "Location short like eg: neu, weu.."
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

variable "k8s_kube_config_path_prefix" {
  type    = string
  default = "~/.kube"
}

variable "srtp_alerts_enabled" {
  type        = bool
  default     = false
  description = "Enable SRTP alerts"
}

variable "srtp_jsm_alerts_enabled" {
  type        = bool
  default     = false
  description = "Enable JSM notifications for SRTP alerts"

  validation {
    condition     = !var.srtp_jsm_alerts_enabled || var.srtp_alerts_enabled
    error_message = "Enable SRTP alerts before enabling JSM notifications."
  }
}

variable "srtp_incident_alerts_enabled" {
  type        = bool
  default     = false
  description = "Enable the incident severity alerts (impact x importance matrix). Rules are created when srtp_alerts_enabled is true, but stay disabled until this flag is set."
}
