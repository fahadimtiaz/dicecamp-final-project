variable "region" {
  description = "AWS region"
  type        = string
  default     = "us-east-1"
}

variable "key_name" {
  description = "Name of existing AWS key pair (you downloaded the .pem from console)"
  type        = string
}

variable "my_ip" {
  description = "Your public IP in CIDR (used to allow SSH). Set to 0.0.0.0/0 if unsure."
  type        = string
  default     = "0.0.0.0/0"
}

variable "instance_type" {
  type    = string
  default = "t3.micro"
}

variable "dockerhub_user" {
  description = "Your Docker Hub username (images are expected at dockerhub_user/server and /client)"
  type        = string
  default     = "fahadimtiaz"
}

variable "server_image_tag" {
  description = "Full image tag for server (dockerhub_user/server:tag)"
  type        = string
  default     = "fahadimtiaz/server:latest"
}

variable "client_image_tag" {
  description = "Full image tag for client (dockerhub_user/client:tag)"
  type        = string
  default     = "fahadimtiaz/client:latest"
}
