variable "enable_dr_poc" {
  type        = bool
  default     = false
  description = <<-EOT
    Master switch for the entire DR proof-of-concept. Defaults to false so
    this never deploys (and never costs anything) by accident. It is meant
    to be true only for the duration of a failover test, then set back and
    applied again to tear everything down — not left running.
  EOT
}

variable "name_prefix" {
  type        = string
  description = "Prefix for all DR resource names, e.g. cluster_name."
}

variable "primary_region" {
  type = string
}

variable "secondary_region" {
  type        = string
  description = "Second AWS region for the DynamoDB Global Table replica and the standby Lambda/API Gateway."
}

variable "hosted_zone_id" {
  type        = string
  default     = ""
  description = <<-EOT
    Route 53 PUBLIC hosted zone ID used for the failover record. Optional:
    if blank, the DR resources (DynamoDB, Lambda, API Gateways, health
    checks) still deploy but the DNS failover record, custom domains and
    certificates are skipped, and failover is observed through the two
    health checks' status instead.
  EOT
}

variable "record_name" {
  type        = string
  default     = "dr-poc"
  description = "Subdomain (relative to the hosted zone) the failover record is created under, e.g. 'dr-poc' -> dr-poc.yourdomain.com."
}

variable "tags" {
  type    = map(string)
  default = {}
}
