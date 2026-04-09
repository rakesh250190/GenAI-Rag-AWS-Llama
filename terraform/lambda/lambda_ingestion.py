import boto3
import json
from docx import Document
import io
from opensearchpy import OpenSearch, RequestsHttpConnection
import requests
import hashlib
from datetime import datetime
import get_aws_secret
from requests_aws4auth import AWS4Auth

# -----------------------
# CONFIG
# -----------------------

bedrock_client= boto3.client("bedrock-runtime")

s3_client = boto3.client("s3")

S3_BUCKET = "itsm-knowledge-document"

sns_client=boto3.client('sns')
sns_topic="arn:aws:sns:ap-south-1:731174283357:Document_Scan_Pipeline_Notification"

INDEX_NAME = "rag-index"

EMBEDDING_MODEL = "nomic-embed-text"
service="es"
region="ap-south-1"

secret = json.loads(get_aws_secret.get_secret())
OPENSEARCH_HOST =  secret['opensearch-host']
llmhost=secret['llm-server']

credentials = boto3.Session().get_credentials()
awsauth = AWS4Auth(
    credentials.access_key,
    credentials.secret_key,
    region,
    service,
    session_token=credentials.token
    )

opensearch_client = OpenSearch(
hosts=[{"host": OPENSEARCH_HOST, "port": 443}],
    http_auth=awsauth,
    use_ssl=True,
    verify_certs=True,
    connection_class=RequestsHttpConnection
)

def lambda_handler(event, context):
    response=s3_client.list_objects(Bucket=S3_BUCKET)
    if 'Contents' not in response:
        print(f"There are no document in {S3_BUCKET}")
        exit(0)
    success_processed_doc=[]
    failed_processed_doc=[]
    for content in response['Contents']:
        doc_check_flag=0
        file = content['Key']
        print("\n\nProcessing document......",file,"")
        doc_content=extract_text(S3_BUCKET,file)
        chunks = chunk_text(doc_content)
        out = generate_embedding(chunks)
        if out ==0:
            success_processed_doc.append(file)
        else:
            failed_processed_doc.append(file)

    sns_notification(success_processed_doc, failed_processed_doc)


def generate_id(text):
    return hashlib.sha256(text.encode()).hexdigest()

def sns_notification(success_doc, failed_doc):
    if len(success_doc) ==0 and len(failed_doc):
        message="\n".join([
        "Hello Team",
        "",
        "Knowledge management syc job is completed. Nothing to process",
        "",
        "Thank you,"
        ])
    else:
        message="\n".join([
        "Hello Team",
        "",
        "Knowledge management syc job is completed. Please find below results",
        "",
        "Succesfully ingested files",
        *success_doc,
        "",
        "Document failed to ingest",
        *failed_doc,
        "",
        "Thank you,"
        ])


    response = sns_client.publish(
    TopicArn=sns_topic,
    Message=message,
    Subject=f'Knowledge Sync Pipeline - {datetime.now()}'
)

def extract_text(bucket, key):
    # -----------------------
    # READ DOCX FILE
    # -----------------------
    file_obj = s3_client.get_object(Bucket=bucket,Key=key)
    file_content=file_obj['Body'].read()
    doc = Document(io.BytesIO(file_content))
    text = "\n".join([para.text for para in doc.paragraphs])
    return text




# # -----------------------
# # CHUNK TEXT
# # -----------------------

def chunk_text(text, chunk_size=500, overlap=50):

    chunks = []
    start = 0

    while start < len(text):
        end = start + chunk_size
        chunks.append(text[start:end])
        start += chunk_size - overlap

    return chunks

########Generate Embedding for Individual Chunks#############
def generate_embedding(chunks):
    embedding_url=f"http://{llmhost}:11434/api/embeddings"
    try:
        for chunk in chunks:
            payload={
              "model": EMBEDDING_MODEL,
               "prompt": chunk}
            response = requests.post(embedding_url, json=payload)
            # print(embedding)
            # print('\n')
            document = {
            "text": chunk,
            "vector": response.json()["embedding"]
            }
            doc_id = generate_id(chunk)
            opensearch_client.index(
                index=INDEX_NAME,
                id=doc_id,
                body=document
            )

    # print("Embedding stored successfully")

        print("Total chunks:", len(chunks))
        return 0
    except Exception as e:
        print("Error in Chunking data")
        print(e)
        return 1

def query_opensearch():
    query = {
    "query": {
        "match_all": {}
    }
    }

    response = opensearch_client.search(
        index="rag-index",
        body=query
    )

    print(response)

