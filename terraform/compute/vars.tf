variable "ec2_instance_type" {
  type=string
  default="t3.xlarge"
}

variable "ami-name" {
default = "ami-0931307dcdc2a28c9"
}

variable "subnet_id" {
  default = "subnet-0e20750b666d32b12"
}

variable "security-group-name" {
  type = string
  default = "llm-security-group"
}

variable "key-pair" {
  default = "llm-kp"
}