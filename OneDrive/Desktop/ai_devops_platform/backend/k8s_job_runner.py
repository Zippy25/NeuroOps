from kubernetes import client, config

def run_job(job_name, image, cpu):
    config.load_kube_config()

    container = client.V1Container(
        name=job_name,
        image=image,
        resources=client.V1ResourceRequirements(
            requests={"cpu": cpu},
            limits={"cpu": cpu}
        )
    )

    template = client.V1PodTemplateSpec(
        spec=client.V1PodSpec(
            containers=[container],
            restart_policy="Never"
        )
    )

    job_spec = client.V1JobSpec(template=template)

    job = client.V1Job(
        api_version="batch/v1",
        kind="Job",
        metadata=client.V1ObjectMeta(name=job_name),
        spec=job_spec
    )

    api = client.BatchV1Api()
    api.create_namespaced_job(namespace="default", body=job)
