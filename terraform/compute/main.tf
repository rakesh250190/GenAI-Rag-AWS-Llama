resource "aws_instance" "llm-server" {
    instance_type = var.ec2_instance_type
    ami = var.ami-name
    subnet_id = var.subnet_id
    key_name = var.key-pair
    vpc_security_group_ids = [aws_security_group.llm-security-group.id]
    user_data = file("${path.module}/user-data.sh")
    ebs_block_device {
      device_name = "/dev/sdh"
      volume_size = 50
      volume_type = "gp3"
    }
    tags = {
      Name="LLM-Server"
    }
}