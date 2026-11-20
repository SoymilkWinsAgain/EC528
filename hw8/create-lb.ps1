$project = "cs528-project-0-508215"
$region = "us-east1"

function Run-Gcloud {
    gcloud.cmd compute @args --project=$project
    if ($LASTEXITCODE -ne 0) {
        throw "gcloud failed: $args"
    }
}

# Allow client requests and health checks to reach the two web servers.
Run-Gcloud firewall-rules create hw8-allow-8080 `
    --network=default --allow=tcp:8080 `
    --source-ranges=0.0.0.0/0 --target-tags=hw8-web

# Check the same port that the Python web server listens on.
Run-Gcloud health-checks create tcp hw8-check `
    --region=$region --port=8080 `
    --check-interval=5s --timeout=2s `
    --healthy-threshold=2 --unhealthy-threshold=2

Run-Gcloud backend-services create hw8-backend `
    --region=$region --load-balancing-scheme=EXTERNAL --protocol=TCP `
    --health-checks=hw8-check --health-checks-region=$region `
    --session-affinity=NONE

# Put each existing VM into a group in its own zone.
foreach ($letter in "b", "c") {
    $zone = "us-east1-$letter"
    $group = "hw8-group-$letter"

    Run-Gcloud instance-groups unmanaged create $group --zone=$zone
    Run-Gcloud instance-groups unmanaged add-instances $group `
        --zone=$zone --instances="hw8-web-$letter"

    Run-Gcloud backend-services add-backend hw8-backend `
        --region=$region --instance-group=$group --instance-group-zone=$zone
}

# Give clients one regional IP and forward TCP port 8080 to the backend.
Run-Gcloud addresses create hw8-lb-ip --region=$region

Run-Gcloud forwarding-rules create hw8-forward `
    --region=$region --load-balancing-scheme=EXTERNAL `
    --address=hw8-lb-ip --ip-protocol=TCP --ports=8080 `
    --backend-service=hw8-backend