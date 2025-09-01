terraform {
  required_providers {
    google = {
      source = "hashicorp/google"
      version = "5.40.0"  # Latest as of August 2025
    }
  }
}

provider "google" {
  project = "wiz-exercise-2025"
  region  = "us-central1"
}