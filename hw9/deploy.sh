#!/usr/bin/env bash
set -e

cd "$(dirname "$0")/.."

PROJECT=cs528-project-0-508215
REGION=us-east1
BUCKET=ec528hw2
CLUSTER=hw9-cluster
TOPIC=hw9-forbidden
IMAGE="$REGION-docker.pkg.dev/$PROJECT/hw9/web:v1"

gcloud config set project "$PROJECT"
gcloud services enable \
  compute.googleapis.com container.googleapis.com \
  artifactregistry.googleapis.com iam.googleapis.com \
  iamcredentials.googleapis.com pubsub.googleapis.com \
  storage.googleapis.com logging.googleapis.com

if ! gcloud artifacts repositories describe hw9 --location="$REGION" >/dev/null 2>&1; then
  gcloud artifacts repositories create hw9 \
    --repository-format=docker --location="$REGION"
fi

gcloud services enable cloudbuild.googleapis.com

BUILD_DIR=$(mktemp -d)
cp hw9/Dockerfile hw4/service1/main.py hw4/service1/requirements.txt "$BUILD_DIR/"

gcloud builds submit "$BUILD_DIR" \
  --project="$PROJECT" --region="$REGION" --tag="$IMAGE"

NUMBER=$(gcloud projects describe "$PROJECT" --format='value(projectNumber)')
NODE_SA="$NUMBER-compute@developer.gserviceaccount.com"

gcloud projects add-iam-policy-binding "$PROJECT" \
  --member="serviceAccount:$NODE_SA" \
  --role=roles/container.defaultNodeServiceAccount --condition=None

gcloud artifacts repositories add-iam-policy-binding hw9 \
  --location="$REGION" --member="serviceAccount:$NODE_SA" \
  --role=roles/artifactregistry.reader

gcloud container clusters create-auto "$CLUSTER" --region="$REGION"
gcloud container clusters get-credentials "$CLUSTER" --region="$REGION"

gcloud pubsub topics create "$TOPIC"
gcloud pubsub subscriptions create hw9-forbidden-sub --topic="$TOPIC"

kubectl create serviceaccount hw9-web
WEB_ID="principal://iam.googleapis.com/projects/$NUMBER/locations/global/workloadIdentityPools/$PROJECT.svc.id.goog/subject/ns/default/sa/hw9-web"

gcloud storage buckets add-iam-policy-binding "gs://$BUCKET" \
  --member="$WEB_ID" --role=roles/storage.objectViewer

gcloud pubsub topics add-iam-policy-binding "$TOPIC" \
  --member="$WEB_ID" --role=roles/pubsub.publisher

gcloud projects add-iam-policy-binding "$PROJECT" \
  --member="$WEB_ID" --role=roles/logging.logWriter --condition=None

kubectl create deployment hw9-web --image="$IMAGE" --replicas=0
kubectl set serviceaccount deployment hw9-web hw9-web
kubectl set env deployment/hw9-web \
  PROJECT_ID="$PROJECT" BUCKET_NAME="$BUCKET" TOPIC_ID="$TOPIC" PORT=8080
kubectl scale deployment hw9-web --replicas=1

kubectl expose deployment hw9-web \
  --type=LoadBalancer --port=80 --target-port=8080

kubectl rollout status deployment/hw9-web
kubectl get deployment,pods,service