variable "libvirt_uri" {
  type        = string
  description = "Authorized libvirt endpoint or the loopback endpoint of an authorized SSH tunnel."
}

variable "vm_name" {
  type        = string
  description = "Unique guest name assigned or approved by the teacher."
}

variable "base_volume_name" {
  type        = string
  description = "Existing guest image approved by the teacher."
}

variable "public_key_path" {
  type        = string
  description = "Path to an Ed25519 public key for the guest."
  default     = "/run/homework/id_ed25519.pub"
}

variable "start_guest" {
  type        = bool
  description = "Start the domain after creation. Set false to attach a console at first boot."
  default     = true
}
