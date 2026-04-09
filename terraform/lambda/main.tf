## REFER ROUTE TABLE ID FOR THE GIVEN SUBNET
data "aws_route_table" "rt" {
  subnet_id = var.subnet_id
}


## CREATE SECRET MANAGER. SECRETS WILL BE STORED MANUALLY OR THROUGH CICD
data "aws_secretsmanager_secret" "rag-secret" {
  name = var.secret-name
}

## CREATE LAMBDA IAM ROLE
resource "aws_iam_role" "lambda_role" {
  name = "lambda-aiops-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Service = "lambda.amazonaws.com"
        }
        Action = "sts:AssumeRole"
      }
    ]
  })
}

## ATTACH AWS PROVIDED POLICIES TO LAMBDA ROLE
resource "aws_iam_role_policy_attachment" "lambda_basic" {
  role       = aws_iam_role.lambda_role.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole"
}

resource "aws_iam_role_policy_attachment" "lambda_vpc_access" {
  role       = aws_iam_role.lambda_role.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSLambdaVPCAccessExecutionRole"
}

## CREATE LAMBDA CUSTOM POLICY
resource "aws_iam_policy" "lambda_custom" {
  name = "lambda-aiops-policy"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [

      # 🔹 OpenSearch access
      {
        Effect = "Allow"
        Action = [
          "es:ESHttpGet",
          "es:ESHttpPost",
          "es:ESHttpPut",
          "es:ESHttpDelete"
        ]
        Resource = "*"
      },

      # 🔹 S3 access
      {
        Effect = "Allow"
        Action = [
          "s3:GetObject",
          "s3:PutObject",
          "s3:ListBucket"
        ]
        Resource = [
          "arn:aws:s3:::itsm-staging-store",
          "arn:aws:s3:::itsm-staging-store/*",
          "arn:aws:s3:::itsm-knowledge-document",
          "arn:aws:s3:::itsm-knowledge-document/*",
          "arn:aws:s3:::itsm-rejected-document",
          "arn:aws:s3:::itsm-rejected-document/*"
        ]
      },

      {
        Effect = "Allow"
        Action = [
          "s3:DeleteObject"
        ]
        Resource = [
          "arn:aws:s3:::itsm-staging-store",
          "arn:aws:s3:::itsm-staging-store/*"
        ]
      },

      # 🔹 Comprehend access
      {
        Effect = "Allow"
        Action = [
          "comprehend:DetectSentiment",
          "comprehend:DetectEntities",
          "comprehend:DetectKeyPhrases",
          "comprehend:DetectDominantLanguage",
          "comprehend:DetectPiiEntities"
        ]
        Resource = "*"
      },
      #  SNS access
      {
        Effect = "Allow"
        Action = [
          "SNS:Publish"
        ]
        Resource = "*"
      },
      #  SNS access
      {
        Effect = "Allow"
        Action = [
          "secretsmanager:GetSecretValue"
        ]
        Resource = data.aws_secretsmanager_secret.rag-secret.arn
      },
      #  Bedrock Guardrail access
      {
        Effect = "Allow"
        Action = [
          "bedrock:ApplyGuardrail"
        ]
        Resource = "*"
      },
      ###X-Ray Access
      {
        "Effect" : "Allow",
        "Action" : [
          "xray:PutTraceSegments",
          "xray:PutTelemetryRecords"
        ],
        "Resource" : "*"
      }

    ]
  })
}

resource "aws_iam_role_policy_attachment" "lambda_custom_attach" {
  role       = aws_iam_role.lambda_role.name
  policy_arn = aws_iam_policy.lambda_custom.arn
}

## CREATE LAMBDA LAYER WITH SHARED LIBRARIES
resource "aws_lambda_layer_version" "lambda-layer" {
  layer_name       = "lambda-layer"
  filename         = "./lambda/lambda-layer.zip"
  source_code_hash = filebase64sha256("./lambda/lambda-layer.zip")

}


###Lambda Security GROUP###

resource "aws_security_group" "lambda_sg" {
  name = "lambda-sg"
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}


## CREATE LAMBDA FUNCTION FOR INGESTION, LLM QUERY, DATA PIPELINE

resource "aws_lambda_function" "lambda-ingestion" {
  function_name    = "lambda_ingestion"
  filename         = "./lambda/lambda_ingestion.zip"
  handler          = "lambda_ingestion.lambda_handler"
  runtime          = "python3.13"
  role             = aws_iam_role.lambda_role.arn
  source_code_hash = filebase64sha256("./lambda/lambda_ingestion.zip")
  layers           = [aws_lambda_layer_version.lambda-layer.arn]
  environment {
    variables = {
      "AWS_SECRET_NAME" = var.secret-name
    }
  }
  timeout = 300
  vpc_config {
    subnet_ids         = [var.subnet_id] # same VPC as OpenSearch
    security_group_ids = [aws_security_group.lambda_sg.id]
  }
}


resource "aws_lambda_function" "lambda_staging_to_main" {
  function_name    = "lambda_staging_to_main"
  filename         = "./lambda/lambda_staging_to_main.zip"
  handler          = "lambda_staging_to_main.lambda_handler"
  runtime          = "python3.13"
  role             = aws_iam_role.lambda_role.arn
  source_code_hash = filebase64sha256("./lambda/lambda_staging_to_main.zip")
  layers           = [aws_lambda_layer_version.lambda-layer.arn]
}



resource "aws_lambda_function" "lambda-rag" {
  function_name    = "lambda_rag"
  filename         = "./lambda/lambda_rag.zip"
  handler          = "lambda_rag.lambda_handler"
  runtime          = "python3.13"
  role             = aws_iam_role.lambda_role.arn
  source_code_hash = filebase64sha256("./lambda/lambda_rag.zip")
  layers           = [aws_lambda_layer_version.lambda-layer.arn]
  environment {
    variables = {
      "AWS_SECRET_NAME" = var.secret-name
    }
  }
  timeout = 600
  vpc_config {
    subnet_ids         = [var.subnet_id] # same VPC as OpenSearch
    security_group_ids = [aws_security_group.lambda_sg.id]
  }
  tracing_config {
    mode = "Active"
  }
}

## CREATE LAMBDA FUNCTION URL FOR LLM QUERY

resource "aws_lambda_function_url" "rag-function-url" {
  function_name      = aws_lambda_function.lambda-rag.function_name
  authorization_type = "NONE"
}

############VPC endpoint for secret manager access

resource "aws_security_group" "endpoint_sg" {
  name = "endpoint_sg"
  ingress {
    from_port       = 443
    to_port         = 443
    protocol        = "tcp"
    security_groups = [aws_security_group.lambda_sg.id]
  }
  egress {
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }
}
resource "aws_vpc_endpoint" "secretsmanager" {
  vpc_id            = var.vpc-id
  service_name      = "com.amazonaws.${var.region_name}.secretsmanager"
  vpc_endpoint_type = "Interface"

  subnet_ids         = [var.subnet_id]
  security_group_ids = [aws_security_group.endpoint_sg.id]

  private_dns_enabled = true
}

resource "aws_vpc_endpoint" "sns" {
  vpc_id            = var.vpc-id
  service_name      = "com.amazonaws.${var.region_name}.sns"
  vpc_endpoint_type = "Interface"

  subnet_ids         = [var.subnet_id]
  security_group_ids = [aws_security_group.endpoint_sg.id]

  private_dns_enabled = true
}
resource "aws_vpc_endpoint" "bedrock" {
  vpc_id            = var.vpc-id
  service_name      = "com.amazonaws.${var.region_name}.bedrock-runtime"
  vpc_endpoint_type = "Interface"

  subnet_ids         = [var.subnet_id]
  security_group_ids = [aws_security_group.endpoint_sg.id]

  private_dns_enabled = true
}

resource "aws_vpc_endpoint" "s3" {
  vpc_id            = var.vpc-id
  service_name      = "com.amazonaws.${var.region_name}.s3"
  vpc_endpoint_type = "Gateway"

  route_table_ids = [data.aws_route_table.rt.id] # same as Lambda subnet
}

