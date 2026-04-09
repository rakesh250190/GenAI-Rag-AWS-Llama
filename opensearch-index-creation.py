#########PYTHON SCRIPT FOR CREATING INDEX################


import boto3
from opensearchpy import OpenSearch, RequestsHttpConnection
from botocore.exceptions import ClientError
from requests_aws4auth import AWS4Auth

# -----------------------
# CONFIG
# -----------------------

INDEX_NAME = "rag-index"

region = "ap-south-1"


OPENSEARCH_HOST="vpc-knowledge-db-a4dnsppdclmeyv4vrch7j5qcoq.ap-south-1.es.amazonaws.com"

service = "es"          # OpenSearch service name

credentials = boto3.Session().get_credentials()
awsauth = AWS4Auth(
    credentials.access_key,
    credentials.secret_key,
    region,
    service,
    session_token=credentials.token
)

# # -----------------------
# # INDEX DEFINITION
# # -----------------------

index_body = {
  "settings": {
    "index": {
      "knn": True
    }
  },
  "mappings": {
    "properties": {
      "text": {"type": "text"},
      "vector": {
        "type": "knn_vector",
        "dimension": 768
      }
    }
  }
}



##########RETRIEVE OPENSEARCH USERNAME AND PASSWORD###########







####OPENSEARCH CLIENT CONNECT#########333
opensearch_client = OpenSearch(
    hosts=[{"host": OPENSEARCH_HOST, "port": 443}],
    http_auth=awsauth,
    use_ssl=True,
    verify_certs=True,
    connection_class=RequestsHttpConnection
)


####CREATE INDEX###########
opensearch_client.indices.create(index=INDEX_NAME, body=index_body)
# response=opensearch_client.list.indices()
# print(response)