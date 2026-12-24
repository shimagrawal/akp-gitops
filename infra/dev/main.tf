variable "app_version" {
  description = "Image tag being promoted. Passed by the Kargo promotion (tf-apply vars)."
  type        = string
}

variable "app_password_version" {
  description = "Bump to generate and write a new password (rotation)."
  type        = number
  default     = 1
}

# Generated in memory for this run only: never written to plan or state.
ephemeral "random_password" "app" {
  length  = 24
  special = false
}

resource "vault_kv_secret_v2" "app" {
  mount = "secret"
  name  = "demo/dev/app"

  # Write-only: sent to Vault, never stored in state. Only re-sent when
  # data_json_wo_version changes, so other promotions keep the same password.
  data_json_wo         = jsonencode({ password = ephemeral.random_password.app.result })
  data_json_wo_version = var.app_password_version

  # Don't read the secret back: the token has no read permission at all.
  disable_read = true
}

# Outputs are non-secret: they go into Git (ConfigMap app-config).
output "app_version" {
  value = var.app_version
}

output "secret_path" {
  value = vault_kv_secret_v2.app.name
}
