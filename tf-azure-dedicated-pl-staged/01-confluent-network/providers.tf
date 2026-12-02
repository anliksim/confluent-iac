# Credentials fall back to the CONFLUENT_CLOUD_API_KEY / CONFLUENT_CLOUD_API_SECRET
# environment variables when the variables are left null (recommended).
provider "confluent" {
  cloud_api_key    = var.confluent_cloud_api_key
  cloud_api_secret = var.confluent_cloud_api_secret
}
