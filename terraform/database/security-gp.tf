#OPENSEARCH SECURITY GROUP CONFIG STARTS HERE#

resource "aws_security_group" "opensearch-sg" {
  name = "opensearch-sg"
}

data "aws_vpc" "vpc-info" {
  id = var.vpc-id
}

resource "aws_vpc_security_group_ingress_rule" "opensearch-sg-ingress" {
  security_group_id = aws_security_group.opensearch-sg.id
  ip_protocol = "tcp"
  cidr_ipv4 = "0.0.0.0/0"
  description = "Security group for opensearch database"
  to_port = 443
  from_port = 443
}


resource "aws_vpc_security_group_egress_rule" "opensearch-sg-egress" {
    security_group_id = aws_security_group.opensearch-sg.id
    ip_protocol = -1
    cidr_ipv4 = "0.0.0.0/0"
    to_port = -1
  
}

#OPENSEARCH SECURITY GROUP CONFIG ENDS HERE###########