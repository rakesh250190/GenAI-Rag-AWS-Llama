import json
import boto3
from opensearchpy import OpenSearch, RequestsHttpConnection
import get_aws_secret
import json
import requests
from requests_aws4auth import AWS4Auth
from aws_xray_sdk.core import xray_recorder, patch_all
import time
import uuid


patch_all()

bedrock_client= boto3.client("bedrock-runtime")

service="es"
region="ap-south-1"
EMBED_MODEL = "nomic-embed-text"
INDEX_NAME="rag-index"
TOP_K = 3
secret = json.loads(get_aws_secret.get_secret())
llmhost=secret['llm-server']

credentials = boto3.Session().get_credentials()
awsauth = AWS4Auth(
    credentials.access_key,
    credentials.secret_key,
    region,
    service,
    session_token=credentials.token
    )


def lambda_handler(event, context):
    body = json.loads(event["body"])
    # print(type(event))
    # print(event)
    question=body['user_query']
    #Check Harmful Content
    with xray_recorder.in_subsegment('guardrail_call'):
        guardrail_response=get_guardrail(question)
    if guardrail_response['action'] != 'NONE':
        return guardrail_response['outputs'][0]['text']
    OPENSEARCH_HOST =  secret['opensearch-host']
    opensearch_client = OpenSearch(
    hosts=[{"host": OPENSEARCH_HOST, "port": 443}],
    http_auth=awsauth,
    use_ssl=True,
    verify_certs=True,
    connection_class=RequestsHttpConnection
    )
    
    contexts = search_context(question,opensearch_client)
    
    response=llm_query(question,contexts)
    return response 


#####Call GUARDRAIL################
####Check for harmful contents###########

def get_guardrail(query):
    response = bedrock_client.apply_guardrail(
    content = [
    {
        "text": {
            "text": query
        }
    }
    ],
    guardrailIdentifier= "mp88ul9na76n",
    guardrailVersion = "1",
    source = "INPUT")
    
    return response

# ---------------------------
# Generate embedding
# ---------------------------
def generate_embedding(query):
    embedding_url=f"http://{llmhost}:11434/api/embeddings"
    payload={
      "model": EMBED_MODEL,
      "prompt": query}

    response = requests.post(embedding_url, json=payload)
    #print(response.json())
    return response.json()["embedding"]


# ---------------------------
# Vector Search
# ---------------------------
def search_context(question,opensearch_client):
    with xray_recorder.in_subsegment('embedding_call'):
        query_embedding = generate_embedding(question)
    

    query = {
        "size": TOP_K,
        "query": {
            "knn": {
                "vector": {
                    "vector": query_embedding,
                    "k": TOP_K
                }
            }
        }
    }
    with xray_recorder.in_subsegment('opensearch_call'):
        response = opensearch_client.search(
            index=INDEX_NAME,
            body=query
        )

 #   print(response)
    contexts = []

    for hit in response["hits"]["hits"]:
        contexts.append(hit["_source"]["text"])

    return contexts

def llm_query(user_query,context):
    
    OLLAMA_URL = f"http://{llmhost}:11434/api/generate"
    prompt=f"""
    You are an IT Support Assistant. Please answer user query based on the passed context. If you are unable to find answer please say no

    context:
    {context}

    user_question:
    {user_query}

    Answer:
    """
    # response = ollama.generate(
    # model= "llama3:8b-instruct-q4_K_M",
    # prompt= prompt,
    # stream= False)
    payload = {
      "model": "llama3:8b-instruct-q4_K_M",
      "prompt": prompt,
      "stream": False  
    }
    start_time = time.time()
    with xray_recorder.in_subsegment('llm_call'):
        response = requests.post(OLLAMA_URL, json=payload)
    latency = time.time()-start_time
    input_token=estimate_tokens(prompt)
    response= response.json()["response"]
    output_tokens=estimate_tokens(response)
    log_llm_metrics('llama3:8b-instruct-q4_K_M',input_token,output_tokens,latency,
                    extra={
                        "user_query":user_query
                    })   

    return response


def log_llm_metrics(model, input_tokens, output_tokens, latency, extra=None):
    log = {
        "event_type": "llm_metrics",
        "request_id": str(uuid.uuid4()),
        "timestamp": int(time.time()),
        "model": model,
        "input_tokens": input_tokens,
        "output_tokens": output_tokens,
        "total_tokens": input_tokens + output_tokens,
        "latency_ms": int(latency * 1000)
    }

    if extra:
        log.update(extra)

    print(json.dumps(log))

def estimate_tokens(text: str) -> int:
    return int(len(text) / 4)