terraform {
  backend "gcs" {
    bucket = "tf-state-YOUR_GCP_PROJECT"   # <-- CHANGE THIS or delete this file to use local state
    prefix = "envs/prod"
  }
}
