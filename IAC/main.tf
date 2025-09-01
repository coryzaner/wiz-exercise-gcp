# VPC and Subnet
resource "google_compute_network" "vpc" {
  name = "wiz-vpc"
}

resource "google_compute_subnetwork" "public_subnet" {
  name          = "public-subnet"
  ip_cidr_range = "10.0.0.0/24"
  network       = google_compute_network.vpc.id
  region        = var.region
}

# Firewall Rules (Vulnerable: Public SSH; Mongo only from GKE)
resource "google_compute_firewall" "allow_ssh" {
  name    = "allow-ssh"
  network = google_compute_network.vpc.id
  allow {
    protocol = "tcp"
    ports    = ["22"]
  }
  source_ranges = ["0.0.0.0/0"]  # Vulnerable: Public SSH
}

resource "google_compute_firewall" "allow_mongo" {
  name    = "allow-mongo"
  network = google_compute_network.vpc.id
  allow {
    protocol = "tcp"
    ports    = ["27017"]
  }
  source_tags = ["gke-cluster"]  # Only from GKE nodes
}

resource "google_compute_firewall" "allow_http" {
  name    = "allow-http"
  network = google_compute_network.vpc.id
  allow {
    protocol = "tcp"
    ports    = ["80", "443"]
  }
  source_ranges = ["0.0.0.0/0"]
}

# DB VM (Outdated Ubuntu 18.04, MongoDB 4.4, permissive IAM)
data "google_compute_image" "ubuntu_old" {
  family  = "ubuntu-2204-lts"
  project = "ubuntu-os-cloud"
}

resource "google_compute_instance" "db_vm" {
  name         = "db-vm"
  machine_type = "e2-micro"
  zone         = var.zone
  boot_disk {
    initialize_params {
      image = data.google_compute_image.ubuntu_old.self_link
    }
  }
  network_interface {
    subnetwork = google_compute_subnetwork.public_subnet.id
    access_config {}  # Public IP
  }
  tags = ["db-vm"]
  metadata_startup_script = <<EOF
#!/bin/bash
apt update
apt install -y mongodb-org=4.4.0 mongodb-org-server=4.4.0 mongodb-org-shell=4.4.0 mongodb-org-mongos=4.4.0 mongodb-org-tools=4.4.0
systemctl start mongod
mongod --auth
mongo --eval 'db.createUser({user:"admin",pwd:"password",roles:["root"]})' admin
EOF
  service_account {
    scopes = ["https://www.googleapis.com/auth/cloud-platform"]  # Vulnerable: Overly permissive
  }
}

# Cloud Storage Bucket (Public readable)
resource "google_storage_bucket" "db_backups" {
  name     = "wiz-db-backups-2025"
  location = "US"
}

resource "google_storage_bucket_iam_member" "public_read" {
  bucket = google_storage_bucket.db_backups.name
  role   = "roles/storage.objectViewer"
  member = "allUsers"  # Vulnerable: Anonymous public read
}

# GKE Cluster
resource "google_container_cluster" "gke_cluster" {
  name     = "wiz-gke"
  location = var.region
  initial_node_count = 1
  network    = google_compute_network.vpc.id
  subnetwork = google_compute_subnetwork.public_subnet.id
  node_config {
    machine_type = "e2-medium"
    tags         = ["gke-cluster"]
  }
}