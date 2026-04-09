
module "opensearch" {
  source        = "./database"
  instance_type = var.instance_type
  region_name   = var.region_name
  username      = var.username
  password      = var.password
}

module "ec2" {
  source            = "./compute"
  ec2_instance_type = var.ec2_instance_type
  ami-name          = var.ami-name

}

module "lambda" {
  source    = "./lambda"
  subnet_id = var.subnet_id

}

module "guardrail" {
  source = "./bedrock"
}

module "s3" {
  source = "./storage"
}