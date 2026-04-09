provider "aws" {
  profile = "<AWS CLI Profile>"
}

terraform {
  backend "s3" {
    bucket  = "<update S3 bucket name>"
    key     = "terraform.tfstate"
    profile = "<AWS CLI Profile>"
  }
}