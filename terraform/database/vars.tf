variable "instance_type" {
  type=string
  default = "t3.small.search"
}

variable "security_gid" {
type = string
default = "value"
}


variable "username" {
  type = string
  description = "Enter opensearch master username"
}



variable "password" {
  type = string
  description = "Enter opensearch master password"
}

variable "security-group-name" {
  type = string
  default = "opensearch-sg"
}


variable "region_name" {
  default = "ap-south-1"
}



variable "db-subnet-id" {
  default = "subnet-02a64190efd3bee3d"
}


variable "db-domain-name" {
  default = "knowledge-db"
}

variable "vpc-id" {
  default = "vpc-0b5974baf9f79821e"
}