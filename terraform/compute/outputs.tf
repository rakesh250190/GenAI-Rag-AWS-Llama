output "ec2-private-ip" {
  value = aws_instance.llm-server.private_ip
}