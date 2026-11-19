param(
    [Parameter(Mandatory)]
    [ValidateSet("b", "c")]
    [string]$ZoneLetter
)

$project = "cs528-project-0-508215"
$zone = "us-east1-$ZoneLetter"
$name = "hw8-web-$ZoneLetter"

$files = @(
    "startup-script=hw4/startup.sh"
    "app-code=hw8/service1/main.py"
    "app-requirements=hw8/service1/requirements.txt"
    "app-env=hw8/app.env"
) -join ","

gcloud.cmd compute instances create $name `
    --project=$project `
    --zone=$zone `
    --machine-type=e2-micro `
    --image-project=debian-cloud `
    --image-family=debian-12 `
    --boot-disk-type=pd-standard `
    --boot-disk-size=10GB `
    --network=default `
    --tags=hw8-web `
    --service-account="hw4-server@$project.iam.gserviceaccount.com" `
    --scopes=cloud-platform `
    --metadata-from-file="$files"