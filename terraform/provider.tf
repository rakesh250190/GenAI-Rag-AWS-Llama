provider "aws" {
  profile = "kubernetes_731174283357"
}

terraform {
  backend "s3" {
    bucket  = "terraform-backend-731174283357-ap-south-1-an"
    key     = "terraform.tfstate"
    profile = "kubernetes_731174283357"
  }
}