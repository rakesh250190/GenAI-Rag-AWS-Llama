variable "region_name" {
  type    = string
  default = "ap-south-1"
}


variable "username" {
  type        = string
  description = "Enter opensearch master username"
}



variable "password" {
  type        = string
  description = "Enter opensearch master password"
}


variable "instance_type" {
  type    = string
  default = "t3.small.search"
}


variable "ec2_instance_type" {
  type    = string
  default = "t3.xlarge"
}

variable "ami-name" {
  default = "ami-0931307dcdc2a28c9"
}


variable "subnet_id" {
  default = "subnet-0e20750b666d32b12"
}

