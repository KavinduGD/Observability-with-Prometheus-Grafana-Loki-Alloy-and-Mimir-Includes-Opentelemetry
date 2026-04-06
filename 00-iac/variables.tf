variable "key_pairs" {
  type = map(object({
    key_pair_name = string
    key_path      = string
  }))
  description = "key pair names and key locations"
}