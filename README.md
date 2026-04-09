# AWS RAG System using Open-Source LLM

A scalable Retrieval-Augmented Generation (RAG) solution built on AWS using Terraform, OpenSearch, and open-source LLMs. This project enables intelligent document querying with semantic search and contextual responses.

# Architecture
• Orchestration – Lambda agent handling query processing, guardrails, retrieval and LLM invocation
• Vector database – Amazon OpenSearch Service for storing embeddings
• Embedding model – nomic-embed-text running on EC2
• LLM – Llama3 hosted on EC2 using Ollama
• Document ingestion – AWS Lambda pipeline for validation and indexing
• Notifications – Amazon SNS
• Observability – AWS Cloudwatch
• Infrastructure As Code – Terraform

![alt text](<RAG Architecture.png>)

# Prerequisites

- AWS Account & AWS Knowledge
- Terraform >= 1.5
- Python >= 3.10
- AWS CLI configured
- Setup SNS Topic, Secret Manager, VPC, Subnet, Key-Pair, S3 Backend
- Update AWS CLI profile name in provider.tf file

# Setup & Execution
Refer below you tube video for end to end setup and testing
https://youtu.be/Yi8kvLnN8lE

# Monitoring & Logging
- AWS CloudWatch logs for Lambda
- X-Ray tracing enabled
