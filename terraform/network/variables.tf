variable "region" {
  type    = string
  default = "eu-west-3"
}
variable "aws_profile" {
  type    = string
  default = "kenbankapp"
}
variable "project" {
  type    = string
  default = "bankapp"
}
variable "vpc_cidr" {
  type    = string
  default = "10.0.0.0/16"
}
variable "azs" {
  type    = list(string)
  default = ["eu-west-3a", "eu-west-3b"]
}
variable "public_subnets" {
  type    = list(string)
  default = ["10.0.1.0/24", "10.0.2.0/24"]
}
variable "app_subnets" {
  type    = list(string)
  default = ["10.0.11.0/24", "10.0.12.0/24"]
}
variable "data_subnets" {
  type    = list(string)
  default = ["10.0.21.0/24", "10.0.22.0/24"]
}
