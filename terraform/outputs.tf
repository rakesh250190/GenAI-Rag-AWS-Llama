# output "ec2-public-ip" {
#   value = module.llm-server-ec2.ec2-public-ip
# }

output "lambda-rag-endpoint" {
  value = module.lambda.lambda-endpoint
}

output "opensearch-endpoint" {
  value = module.opensearch.opensearch-dns
}

output "llm-server-ip" {
  value = module.ec2.ec2-private-ip
}