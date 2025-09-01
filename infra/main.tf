provider "google" {
  project = var.project_id
  region  = var.region
}

# Public-readable GCS bucket for DB backups (required for the exercise demo)
resource "google_storage_bucket" "db_backups" {
  name                        = "tasky-coryz-backups"   # change if taken (must be globally unique)
  location                    = var.region
  uniform_bucket_level_access = true
  public_access_prevention    = "inherited"
  versioning { enabled = true }
}

resource "google_storage_bucket_iam_binding" "public_view" {
  bucket  = google_storage_bucket.db_backups.name
  role    = "roles/storage.objectViewer"
  members = ["allUsers"]  # public read + list
}

output "bucket_name" { value = google_storage_bucket.db_backups.name }
