# Kubernetes secret for PgAdmin credentials
# This resource creates a Kubernetes secret using data from AWS Secrets Manager

# Data source to retrieve PgAdmin credentials from Secrets Manager
data "aws_secretsmanager_secret_version" "pgadmin_credentials" {
  secret_id = var.pgadmin_secret_arn
}

# Create Kubernetes secret for PgAdmin
resource "kubernetes_secret" "pgadmin_secret" {
  metadata {
    name      = "pgadmin-secret"
    namespace = "devsu-app"
  }

  data = {
    PGADMIN_DEFAULT_EMAIL    = jsondecode(data.aws_secretsmanager_secret_version.pgadmin_credentials.secret_string)["email"]
    PGADMIN_DEFAULT_PASSWORD = jsondecode(data.aws_secretsmanager_secret_version.pgadmin_credentials.secret_string)["password"]
  }

  type = "Opaque"

  depends_on = [
    kubernetes_namespace.devsu_app
  ]
}
