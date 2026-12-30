# Both U7 Pros sat on 5GHz ch36 via "auto", so Overloop shared airtime with
# Meterkast. Pinned to separate channels so the controller can't pick the same one again.

import {
  to = unifi_device.meterkast
  id = var.ap_meterkast_mac
}

import {
  to = unifi_device.overloop
  id = var.ap_overloop_mac
}

resource "unifi_device" "meterkast" {
  mac               = var.ap_meterkast_mac
  name              = "AP Meterkast"
  forget_on_destroy = false

  radio {
    name             = "ng"
    min_rssi_enabled = true
    min_rssi         = var.min_rssi
  }

  radio {
    name             = "na"
    channel          = "36"
    ht               = 80
    min_rssi_enabled = true
    min_rssi         = var.min_rssi
  }
}

resource "unifi_device" "overloop" {
  mac               = var.ap_overloop_mac
  name              = "AP Overloop"
  forget_on_destroy = false

  radio {
    name             = "ng"
    min_rssi_enabled = true
    min_rssi         = var.min_rssi
  }

  # 149 is rejected by the controller's regulatory domain; 100 is DFS but clear of 36-48.
  radio {
    name             = "na"
    channel          = "100"
    ht               = 40
    min_rssi_enabled = true
    min_rssi         = var.min_rssi
  }
}
