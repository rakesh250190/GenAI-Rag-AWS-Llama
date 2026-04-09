
resource "aws_opensearch_domain" "knolwdge-db" {
  domain_name = var.db-domain-name
  cluster_config {
    instance_type = var.instance_type
    instance_count = 1
    dedicated_master_enabled = false
    zone_awareness_enabled = false
  }
  
  vpc_options {
    subnet_ids = [var.db-subnet-id]
    security_group_ids = [aws_security_group.opensearch-sg.id]
    
  }
  advanced_security_options {
    enabled = false
    internal_user_database_enabled=true
    master_user_options {
      master_user_name = var.username
      master_user_password = var.password
    }
  }
 ebs_options {
   ebs_enabled = true
   volume_size = 40
   volume_type = "gp3"
 }
}

