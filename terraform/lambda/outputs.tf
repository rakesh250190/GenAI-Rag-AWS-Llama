output "lambda-endpoint" {
  value = aws_lambda_function_url.rag-function-url.function_url
}