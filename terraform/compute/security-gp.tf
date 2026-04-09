##EC2 Security Group START HERE############

resource "aws_security_group" "llm-security-group" {
  name = var.security-group-name
}

resource "aws_vpc_security_group_ingress_rule" "llm-security-group-ingress1" {
  security_group_id = aws_security_group.llm-security-group.id
  ip_protocol = "tcp"
  from_port = 22
  to_port = 22
  cidr_ipv4 = "0.0.0.0/0"
  description = "SSH Rule"
}

resource "aws_vpc_security_group_ingress_rule" "llm-security-group-ingress2" {
  security_group_id = aws_security_group.llm-security-group.id
  ip_protocol = "tcp"
  from_port = 11434
  to_port = 11434
  cidr_ipv4 = "0.0.0.0/0"
  description = "LLM Rule"
  }

resource "aws_vpc_security_group_egress_rule" "llm-security-group-egress" {
  security_group_id = aws_security_group.llm-security-group.id
  to_port = -1
  ip_protocol = -1
  cidr_ipv4 = "0.0.0.0/0"
  description = "outbound allow"
}