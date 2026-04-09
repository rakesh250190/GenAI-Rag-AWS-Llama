resource "aws_s3_bucket" "buckets" {
  for_each = toset(var.bucket-name)
  bucket = each.value
  force_destroy = true
}