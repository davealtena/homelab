variable "ap_meterkast_mac" {
  description = "MAC of the AP Meterkast U7 Pro (kept out of Git)."
  type        = string
}

variable "ap_overloop_mac" {
  description = "MAC of the AP Overloop U7 Pro (kept out of Git)."
  type        = string
}

variable "min_rssi" {
  description = "Clients below this RSSI (dBm) are kicked so they roam to a closer AP."
  type        = number
  default     = -75
}
