import boto3
import os
from docx import Document
import io
import re
from datetime import datetime


#####Initialization
comprehend = boto3.client('comprehend')
s3_client=boto3.client("s3")
sns_client=boto3.client('sns')
sns_topic="arn:aws:sns:ap-south-1:731174283357:Document_Scan_Pipeline_Notification"

##Match pattern for AWS Access Key ID, Password, Private Key, jdbc connection. bearer token
SECRET_PATTERNS = [
    r'AKIA[0-9A-Z]{16}',              # AWS Access Key
    r'(?i)password\s*=\s*.+',         #Password key word matching
    r'-----BEGIN PRIVATE KEY-----',   #Private Key
    r'jdbc:mysql:\/\/',
    r'Bearer\s+[A-Za-z0-9\-\._~\+\/]+=*',
]

s3_staging_bucket="itsm-staging-store"  #Staging bucket. User will upload document here
s3_km_bucket="itsm-knowledge-document"  #All validated documents will be sent here
s3_rejected_document="itsm-rejected-document"   #document failed validation will be moved here

##Main Function
def lambda_handler(event, context):
    bucket = s3_staging_bucket
    rejected_docs=[]
    processed_docs=[]
    rejected_log=[]
    response=s3_client.list_objects(Bucket=bucket)    ##List all files from staging bucket
    if 'Contents' not in response:
        print("There are no document in staging bucket")
        return  "Nothing to process"

    for content in response['Contents']:
        doc_check_flag=0   #This variable is used to identify if pattern found in document
        file = content['Key']
        print("\n\nProcessing document......",file,"")
        text=extract_text(bucket,file)
        secret_finding=detect_secrets(text)
        if secret_finding:
            print("\nSECRET FOUND...........")
            print(secret_finding)
            rejected_log.append(f'file: {file}')
            rejected_log.append(f'{secret_finding}')
           
            doc_check_flag=1
        
        pii_finding=detect_PII(text)    #Find PII in document
        if len(pii_finding['Entities']) > 0:
             print("\nPII FOUND...............")
             print(pii_finding['Entities'])
             rejected_log.append(f'file: {file}')
             rejected_log.append(f'{pii_finding['Entities']}')
             #rejected_log="\n"+rejected_log+f'{pii_finding['Entities']}'
             doc_check_flag=1


        if doc_check_flag == 0:
            output=move_to_document_source(bucket,file)
            if output:
                processed_docs.append(file)
                print(f'Document {file} is clean and sent to {s3_km_bucket} bucket')
            else:
                print(f"Error in moving document {file} to {s3_km_bucket} bucket")
        else:
            output=move_to_rejected(bucket,file)
            if output:
                rejected_docs.append(file)
                print(f'Document {file} is rejected and sent to {s3_rejected_document} bucket')
            else:
                print(f"Error in moving document {file} to {s3_rejected_document} bucket")

    #Prepare Notification Message
    message="\n".join([
    "Hello Team",
    "",
    "Document Scan pipeline is completed",
    "",
    "Succesfully processed file",
    *processed_docs,
    "",
    "Rejected Files:",
    *rejected_docs,
    "",
    "Rejected Reson:",
    *rejected_log,
    ])
    
    notify_admin_team(message)

#Extract text from document
def extract_text(bucket, key):
    file_obj = s3_client.get_object(Bucket=bucket,Key=key)
    file_content=file_obj['Body'].read()
    doc = Document(io.BytesIO(file_content))
    text = "\n".join([para.text for para in doc.paragraphs])
    return text

#Detect secret. Match with pattern SECRET_PATTERN
def detect_secrets(text):
    findings = []
    for pattern in SECRET_PATTERNS:
        if re.search(pattern, text):
            findings.append(pattern)
    return findings

#Detect PII in document. Use AWS Comprehend
def detect_PII(text):
    response = comprehend.detect_pii_entities(Text=text,
                                              LanguageCode='en')
    return response

###Processed document will be moved to s3_km_bucket
def move_to_document_source(source_bucket,key):
    DEST_BUCKET=s3_km_bucket
    response=move_file_function(DEST_BUCKET,source_bucket,key)
    return response

###Rejected document will be moved to s3_rejected_document
def move_to_rejected(source_bucket, key):
    DEST_BUCKET=s3_rejected_document
    response=move_file_function(DEST_BUCKET,source_bucket,key)
    return response

def move_file_function(DEST_BUCKET,source_bucket,key):
    try:
            s3_client.copy_object(
                Bucket=DEST_BUCKET,
                Key=key,
                CopySource={'Bucket': source_bucket,'Key': key},
                MetadataDirective='COPY'
            )
            s3_client.head_object(Bucket=DEST_BUCKET, Key=key)
            s3_client.delete_object(Bucket=source_bucket, Key=key)
            return True
    except Exception as e:
        print(f'exception in moving document: {e}')
        return False
    
##Send SNS Notification
def notify_admin_team(message):
    processing_dt=datetime.now()
    response = sns_client.publish(
    TopicArn=sns_topic,
    Message=message,
    Subject=f'Document Scan Pipeline Result - {processing_dt}'
)
    print(response)