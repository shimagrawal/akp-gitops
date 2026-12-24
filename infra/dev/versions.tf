terraform {
  # >= 1.11 for ephemeral resources and write-only arguments. This also works
  # as a canary: the first promotion fails here if Kargo's OpenTofu is older.
  required_version = ">= 1.11.0"

  required_providers {
    vault  = { source = "hashicorp/vault", version = "~> 5.0" }
    random = { source = "hashicorp/random", version = "~> 3.7" }
  }

  # State is a Secret in namespace tofu-state, locked with a Lease. Connection
  # comes from env set by the promotion: KUBE_HOST, KUBE_TOKEN,
  # KUBE_CLUSTER_CA_CERT_DATA (Kargo secret "tofu-state").
  backend "kubernetes" {
    secret_suffix = "demo-dev"
    namespace     = "tofu-state"
    # The backend always loads a kubeconfig before applying KUBE_HOST and
    # KUBE_TOKEN, and fails if none can be found ("no configuration has been
    # provided"). A missing file is the one case it skips, so point it at one.
    config_path = "./no-kubeconfig"
  }
}

# VAULT_ADDR and VAULT_TOKEN come from env (Kargo secret "vault-tofu").
provider "vault" {
  # The token may only write demo/dev/app; it can't create child tokens.
  skip_child_token = true
}
