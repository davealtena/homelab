terraform {
  required_version = ">= 1.10"

  required_providers {
    unifi = {
      source  = "filipowm/unifi"
      version = "1.1.0"
    }
  }
}

provider "unifi" {
  # UNIFI_USERNAME / UNIFI_PASSWORD / UNIFI_API / UNIFI_INSECURE from the environment (op run).
}
