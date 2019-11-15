# Having fun with Docker

## Pre-requisites

Here we assume you have installed [Docker](https://www.docker.com) on your machine (Docker for Windows, Docker for Mac, snap).


## Let's run things

To get warmed up, let's run the most famous program (ever):

```console
docker run hello-world
```

You should get an output similar to this:

```
Unable to find image 'hello-world:latest' locally
latest: Pulling from library/hello-world
1b930d010525: Pull complete
Digest: sha256:c3b4ada4687bbaa170745b3e4dd8ac3f194ca95b2d0518b417fb47e5879d9b5f
Status: Downloaded newer image for hello-world:latest

Hello from Docker!
...
```

Note what happened:  
1. The Docker client contacted the Docker daemon.
2. The Docker daemon pulled the "hello-world" image from the Docker Hub.
   (amd64)
3. The Docker daemon created a new container from that image which runs the
   executable that produces the output you are currently reading.
4. The Docker daemon streamed that output to the Docker client, which sent it
   to your terminal.

More interesting, want to play with "BASH"?, just run this:  
```console
docker run --rm -it ubuntu bash
```


## Where is my stuff?

To run the container, we saw Docker downloaded/pulled an image, we can see it here:  
```console
docker images
```

And get its own history:  
```console
docker image history hello-world
```

Let's check for containers:  
```console
docker ps
```

```
CONTAINER ID IMAGE       COMMAND  CREATED       STATUS                   NAMES
```


But,  
```console
docker ps --all
```

```
CONTAINER ID IMAGE       COMMAND  CREATED       STATUS                   NAMES
cef35534e120 hello-world "/hello" 5 minutes ago Exited (0) 3 minutes ago pensive_khorana
```

While the container we used for running `bash` is gone, the one used for running `hello-world` is still around.
That is because a container that is done working stays there until deleted.  

To have a container being removed after it exits, you need the `--rm` option.

Or, you can remove the container by hand:  
```console
docker rm pensive_khorana
```

## Cleaning up...

When you use containers, you tend to create and download a big number of images.  
```console
docker images
```

Do not forget to clean up from time to time. Here we will simply remove that `hello-world` image we got:  
```console
docker rmi hello-world
```

There are more things we can do like networks, storages, etc. But, well, there is Kubernetes!

---

# Having more fun with Kubernetes

## Create a Kubernetes Cluster

First we need to create a cluster, I will use my Azure Subscription to do that.  
But you can use Amazon, Google Cloud, your laptop (Docker for Windows/Mac, microk8s on Ubuntu Linux, etc), your OpenStack

Get the Kubernetes versions available in Japan:

```console
az aks get-versions --location 'japan east' --query 'orchestrators[].orchestratorVersion'
```

```console
az login
az group create --name puretech-jp --location japaneast

time az aks create --resource-group puretech-jp \
  --name puretech-k8s \
  --node-count 3 \
  --enable-addons monitoring \
  --generate-ssh-keys
```

This takes about 10 minutes on Azure Japan. At some point the cluster is avalaible:  
```console
az aks list -o table
```

```
Name          Location   ResourceGroup   KubernetesVersion   ProvisioningState   Fqdn
--------      ---------  --------------  ------------------  ------------------  --------------------------
puretech-k8s  japaneast  genesys-jp      1.13.12             Succeeded           xxxxxx.japaneast.azmk8s.io
```

Notice the FQDN, yes with cloud implementations, you generally get an FQDN you can use...

If you do not have the Kubectl client you can get it with: `az aks install-cli`.  

To be able to talk to the cluster, via `kubectl`, we need some credentials. With Azure this is very easy:  
```console
az aks get-credentials --resource-group puretech-jp --name puretech-k8s
```

## Deployments & Pods

Let's check the k8s nodes, so we know also which Kubernetes version we use:  

```console
kubectl get nodes
```

```
NAME                                STATUS   ROLES   AGE   VERSION
aks-agentpool-23925959-vmss000000   Ready    agent   77m   v1.13.12
aks-agentpool-23925959-vmss000001   Ready    agent   77m   v1.13.12
aks-agentpool-23925959-vmss000002   Ready    agent   77m   v1.13.12
```


During this course, we will use some Docker images from my hub [gildas/helloworld](https://hub.docker.com/repository/docker/gildas/helloworld). You can find the source code of the application on Github at [gildas/helloworld](https://github.com/gildas/helloworld).

To run an image on Kubernetes, we create a `Deployment`:

```console
kubectl create deployment helloworld --image=gildas/helloworld:1.0.0
```

A `Deployment` is like a manager that will ensure its team members are doing fine and work normally. In this case, a team member is a `Pod`.  
A `Deployment` is actually handled by a `ReplicaSet` will be like the team leader that ensures its team does the proper work. IN other words, it maintain the number of `Pod`s for the `Deployment` within certain specifications.  
A `Pod` is a group of running `Containers` that can be seen as a single *host*. Most of the time `Pod`s contain only one container. You can have more: one container to run the task, one to collect logs and send them to a log collector.  

Now, if the `Pod` happens to crash, die, etc, the `Deployment` will create another identical `Pod`:

```console
kubectl delete pod helloworld-58fcfb679-k8ph4
```

As you can see the new pod is created almost instantly.  In the case (our) someone deleted the `Pod`, the `Deployment` pays attention to have a viable new `Pod` before decomissioning the old `Pod`.

To see what happened recently, you can get the `Events`:  
```console
kubectl get events
```

And you can get detailed information about the `Deployment`, `Pod`s:
```console
kubectl describe deployments.apps helloworld
kubectl describe pods helloworld-58fcfb679-2p8jz
```

## Services

As amazing as it is to run this fantastic application, well, we haven't seen much so far... We do not know how to request anythning from this running `Pod`.

This is because a `Deployment` and its `Pod`s are not accessible, they just run.

To access an application that can take queries, we need to create a `Service` that will tell how we can access the `Pod`:  
```console
kubectl expose deployment helloworld --type=LoadBalancer --port=80 --target-port=3000
```

Since we are on a Cloud Provider that supports load balancers, after a few seconds, the new service gets an external IP address that we can access:  
```console
kubectl get services
```

```
NAME                 TYPE           CLUSTER-IP   EXTERNAL-IP     PORT(S)          AGE
service/helloworld   LoadBalancer   10.0.8.19    52.155.117.47   80:32165/TCP   119s
```

We can now get our hello World!:  
```console
curl http://52.155.117.47
```

```
Hello world!
```

## Scaling

Now, our new service is a phenomenal success, we get customers from all over the world, more importantly, we get an ever increasing amount of webpage hits. Clearly, we cannot cope up with the pace with just one instance (`Pod`).

Kubernetes allows us to scale up (or down) a `Deployment` very easily:  
```console
kubectl scale deployment helloworld --replicas 2
```

The `Deployment` sets its *desired* replicas count to 2. And you can see the `Pods` being created accordingly. They are also maintained alive.

Once again, the events will show what happened:  
```console
kubectl get events
```

This is called static scaling, since we were the ones to decide we need more `Pod`s. Kubernetes supports another concept called "Horizontal Pod Autoscaling", if your cloud provider supports it, we can now let Kubernetes decide if more or less `Pod`s are needed:  
```console
kubectl autoscale deployment helloworld  --min 2 --max 10 --cpu-percent 50
```

To see the autoscaler in action, we can fake traffic like this:  
```console
kubectl run --rm -it --generator run-pod/v1 --image busybox load-generator /bin/sh -- -c \
  "while true; do wget -q -O- http://helloworld.default.svc.cluster.local > /dev/null; done"
```

Note: I was not able to generate enough traffic in my test...

## Upgrading

Now that we are successful, we started to get some feedback that our webpage is not really appealing... Time to upgrade!

Let's pretend the developers wen back to their compilers and got us something a lot nicer... we received version 3.0.0

We need to deploy that new version without disrupting the existing service.

```console
kubectl set image deployment helloworld helloworld=gildas/helloworld:3.0.0
kubectl rollout status deployment helloworld
```

Now, the unclear role of the `ReplicaSet` will come to full sense: since we upgraded we have 2 `ReplicatSet`s, one that carries the old version of the image and one that carries the new version:  
```console
kubectl get replicasets
```

```
NAME                    DESIRED   CURRENT   READY   AGE
helloworld-58fcfb679    0         0         0       148m
helloworld-5c84868445   2         2         2       7m27s
```

This allows us to "roll back" a version of our `Deployment` if the new version is a true catastrophy...

This is a simple rollout strategy and more are available (blue/green, red/black, etc) in Kubernetes as well as from third party vendors.

## Graduate to YAML

Until now, we did everything manually and it was fun (wasn't it?). But this does not scale when you have to handle thousands of objects and keep track of your actions.

Turns out, Kubernetes uses some scripting language: YAML. You can describe a full application with YAML files and simply apply them when deploying.

As an example these are the YAML files to create the app we used so far:

```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: helloworld
  labels:
    app: helloworld
spec:
  replicas: 2
  selector:
    matchLabels:
      app: helloworld
  template:
    metadata:
      labels:
        app: helloworld
    spec:
      containers:
      - name: helloworld
        image: gildas/helloworld:3.0.0
---
apiVersion: v1
kind: Service
metadata:
  name: helloworld
  labels:
    app: helloworld
spec:
  type: LoadBalancer
  selector:
    app: helloworld
  ports:
  - port: 80
    protocol: TCP
    targetPort: 3000
```

You apply them like this:  
```console
kubectl apply -f myspecs.yaml
```

This will create the `Service`, `Deployment`, `ReplicaSet`, and `Pod`s.

# Having way too much fun with Kubernetes

## Weave Scope

To see you Kubernetes cluster in a more graphical environment, there are many tools from the original [Kubernetes Dashboard](https://github.com/kubernetes/dashboard) to more modern tools.

Here is a nice one, I found out (only) recently:  
```console
kubectl apply -f "https://cloud.weave.works/k8s/scope.yaml?k8s-version=$(kubectl version | base64 | tr -d '\n')"
kubectl port-forward -n weave "$(kubectl get -n weave pod --selector=weave-scope-component=app -o jsonpath='{.items..metadata.name}')" 4040
```

We use a `port-forward` here to check the dashboard. This means you access Weave Scope by pointing your browser to http://localhost:4040.

## HELM

Maintaining a plethora of YAML scripts to deploy and maintain you application is progress, but ultimately it becomes a mess. Even if you maintain them through version control (like git).

Some Microsoft folks worked on this and delivered to the Open Source community a Package Manager for Kubernetes: HELM (https://helm.sh)

### Download Helm

First you need to acquire [Helm](https://helm.sh).

On Windows, with [chocolatey](https://chocolatey.com):  
```posh
choco install -y kubernetes-helm
```

On MacOS, using [Homebrew](https://brew.sh):  
```console
brew install kubernetes-helm
```

On Linux, using [snap](https://snapcraft.io):  
```console
sudo snap install helm
```

If you are still at *Stone Age* and download your software from webpages, just go to: https://github.com/kubernetes/helm/releases

### Deploy Helm

Since most of the modern implementations of Kubernetes implement [Role Based Access Control](https://kubernetes.io/docs/reference/access-authn-authz/rbac/), you should first add the proper roles and accounts to your Kubernetes cluster:  
```console
kubectl create serviceaccount --namespace kube-system tiller
kubectl create clusterrolebinding tiller-cluster-rule \
  --clusterrole=cluster-admin \
  --serviceaccount=kube-system:tiller
```

Then you can deploy Helm:
```console
helm init --service-account tiller --node-selectors "beta.kubernetes.io/os=linux"
kubectl rollout status deployment --namespace kube-system tiller-deploy
```

### Deploy with Helm

First, let's clean up our cluster:

```console
kubectl delete horizontalpodautoscalers helloworld
kubectl delete service helloworld
kubectl delete deployment helloworld
```

Then (from https://github.com/gildas/helloworld), we will install the Helm Chart:  
```console
helm install chart/helloworld
```

If you do not want the default (and fun) way of helm naming a release, you can force it with the `--name` option.

Helm will make upgrades, installations, and uninstallations a lot easier as many times, the action is done via one-liners.

To upgrade to a new version of the Helm Chart, simply run:  
```console
helm upgrade lazy-baboon chart/helloworld
```

Once we are done:
```console
helm delete lazy-baboon --purge
```

## Prometheus

Prometheus has become other the years the de facto standard for monitoring in the Kubernetes world. It is in fact part of the [Cloud Native Computing Foundation (CNCF)](https://www.cncf.io/). Like Kubernetes, etc.

Prometheus is a monitoring and alerting platform. It's an open-source project and was written initially by SoundCloud (a Music Streaming provider).

Prometheus has been bundled into Helm Charts to make its deployment easier.  
First, we need to deploy the Prometheus Custom Resource Definitions (new Kubernetes Objects):  
```console
kubectl apply -f https://raw.githubusercontent.com/coreos/prometheus-operator/master/example/prometheus-operator-crd/alertmanager.crd.yaml
kubectl apply -f https://raw.githubusercontent.com/coreos/prometheus-operator/master/example/prometheus-operator-crd/prometheus.crd.yaml
kubectl apply -f https://raw.githubusercontent.com/coreos/prometheus-operator/master/example/prometheus-operator-crd/prometheusrule.crd.yaml
kubectl apply -f https://raw.githubusercontent.com/coreos/prometheus-operator/master/example/prometheus-operator-crd/servicemonitor.crd.yaml
kubectl apply -f https://raw.githubusercontent.com/coreos/prometheus-operator/master/example/prometheus-operator-crd/podmonitor.crd.yaml
```

Wait for a few seconds, then deploy the Prometheus Operator:  
```console
helm install stable/prometheus-operator \
  --name prometheus-operator \
  --namespace monitoring \
  --set prometheusOperator.createCustomResource=false
```

There might be some warnings, but generally it runs within a minute or two. Remember you can watch stuff being created:  
```console
watch -n 1 kubectl get -n monitoring pods,deployments,services
```

Just after installing, most of the data is empty. You can get something wby generating some traffic to your HelloWorkd app:
```console
kubectl run --rm -it --generator run-pod/v1 --image busybox load-generator /bin/sh -- -c \
  "while true; do wget -q -O- http://helloworld.default.svc.cluster.local > /dev/null; done"
```
Don't let it run too long as you will saturate your cluster (remember we have only one node)... Right now, I will wait until I get some error, so the AlertManager has something (see later).

As a quick dive, we will forward traffic to Prometheus console, so we can play a little:  
```console
kubectl port-forward -n monitoring prometheus-prometheus-operator-prometheus-0 9090
```

Then open a webpage at http://localhost:9090

Let's get some [metrics](https://prometheus.io/docs/prometheus/latest/querying/examples):  
- Show all http requests:  
  ``
- Show the rate of all http requests (grouped by 5 minutes):
  `rate(http_request_total[5m])`
- Show the rate of http requests that failed:
  `rate(http_request_total{statuscode !~ "2.*"}[5m])`
- See also [PromQL for Humans](https://timber.io/blog/promql-for-humans/)

As fun as it is, this is not the sexiest way to look at metrics... and certainly not the easiest one.
Fortunately, there is [Grafana](https://grafana.com).

For now, let's port forward our grafana dashboard (it was installed with the Helm Chart!):  
```console
kubectl port-forward -n monitoring \
  $(kubectl get  pods -n  monitoring --selector app=grafana --output name) \
  3000
```

Then open a webpage at http://localhost:3000 and login as *amin*, password: *prom-operator*.

It seems *Kubernetes/Nodes* is the one that can display something early.

Finally, there is also the `AlertManager` that comes with Prometheus. It handles alerts sent by apps and the Prometheus server, triages them and routes them to various systems like email, Slack, Microsoft Teams, etc.

You can have a quick look at the Alert Manager:  
```console
kubectl port-forward -n monitoring alertmanager-prometheus-operator-alertmanager-0 9093
```

Final. final notes on Prometheus...
- Most of the Cloud providers provide now some integration with Prometheus. making its deployment even easier:  
  - Amazon EKS: https://eksworkshop.com/monitoring/deploy-prometheus
  - Google GKS: [StackDriver and Prometheus](https://cloud.google.com/monitoring/kubernetes-engine/prometheus)
  - Microsoft Azure: [Azure Monitor](https://azure.microsoft.com/en-us/blog/azure-monitor-for-containers-with-prometheus-now-in-preview) exposes Prometheus endpoints.
- More and more application, including GENESYS ones, provide some data for Prometheus (a.k.a. node exporters)

### Cleaning

Uninstall the Chart and the CustomResourceDefinitions:  
```console
helm delete prometheus-operator --purge
kubectl delete crd prometheuses.monitoring.coreos.com
kubectl delete crd prometheusrules.monitoring.coreos.com
kubectl delete crd servicemonitors.monitoring.coreos.com
kubectl delete crd podmonitors.monitoring.coreos.com
kubectl delete crd alertmanagers.monitoring.coreos.com
```

## Istio


### Get the client CLI

Make sure you have the `istioctl` client installed.

On Linux:  
```console
curl -L https://git.io/getIstio | sh -
sudo install -m0755 -p -t /usr/local/bin bin/istioctl
```
(If you use SELinux, make sure you set the context appropriately)

On MacOS:  
```console
brew install istioctl
istioctl collateral --zsh -o ~/.config/zsh/completion/external/src
```

On Windows:  
```posh
# Specify the Istio version that will be leveraged throughout these instructions
$ISTIO_VERSION="1.3.5"

# Enforce TLS 1.2
[Net.ServicePointManager]::SecurityProtocol = "tls12"
$ProgressPreference = 'SilentlyContinue'; Invoke-WebRequest -URI "https://github.com/istio/istio/releases/download/$ISTIO_VERSION/istio-$ISTIO_VERSION-win.zip" -OutFile "istio-$ISTIO_VERSION.zip"
Expand-Archive -Path "istio-$ISTIO_VERSION.zip" -DestinationPath .
```

### Deploy Istio

Add the Helm Repository for Istio:  
```console
helm repo add istio.io https://storage.googleapis.com/istio-release/releases/1.3.5/charts/
helm repo update
```

Then deploy the Helm Chart for Istio Custom Resource Definitions:  
```console
helm install istio.io/istio-init --name istio-init --namespace istio-system
```

Now, we need to prepare some credentials for both Grafana and Kiali (Service Mesh Observability).  
```console
kubectl create secret generic -n istio-system grafana \
  --from-literal username=grafana \
  --from-literal passphrase=password

kubectl create secret generic -n istio-system kiali \
  --from-literal username=kiali \
  --from-literal passphrase=password
```

Finally, deploy The Istio Helm Chart:  
```console
helm install istio.io/istio --name istio --namespace istio-system --version 1.3.5 \
  --set global.controlPlaneSecurityEnabled=true \
  --set global.mtls.enabled=true \
  --set grafana.enabled=true --set grafana.security.enabled=true \
  --set tracing.enabled=true \
  --set kiali.enabled=true \
  --set global.defaultNodeSelector."beta\.kubernetes\.io/os"=linux
```

We can now access the Grafana dashboard:
```console
istioctl dashboard grafana
```

### Deploy HelloWorld

Let's deploy our Hello World in an Istio environment.

First, we will tell the *default* namespace to let Istio create extra stuff automatically:  
```console
kubectl label namespace default istio-injection=enabled
```

And we deploy our amazing application, just the way we did before:  
```console
helm install chart/helloword
```

If you are watching the pods, this time you will see they went through an intialization phase and each pod now has 2 containers running: the application and the istio-proxy (sidecar):  

```console
kubectl describe pod lazy-wompa-helloworld-6cc45c754f-dp622
```

Let's check the application works as designed:
```console
RELEASE=$(helm ls --output json | jq -r '.Releases[] | select(.Chart | contains("helloworld")) | .Name')
kubectl run --rm -it --generator run-pod/v1 --image busybox load-generator /bin/sh -- -c \
  "wget -q -O- http://${RELEASE}-helloworld.default.svc.cluster.local"
```

Now, we need to add an Istio Gateway and an Istio Virtual Service:
```console
kubectl apply -f- <<EOF
apiVersion: networking.istio.io/v1alpha3
kind: Gateway
metadata:
  name: helloworld-gateway
spec:
  selector:
    istio: ingressgateway # use istio default controller
  servers:
  - port:
      number: 80
      name: http
      protocol: HTTP
    hosts:
    - "*"
---
apiVersion: networking.istio.io/v1alpha3
kind: VirtualService
metadata:
  name: helloworld
spec:
  hosts:
  - "*"
  gateways:
  - helloworld-gateway
  http:
  - match:
    - uri:
        exact: /
    route:
    - destination:
        host: ${RELEASE}-helloworld
        port:
          number: 3000
EOF
```

Let's get the Istio Ingress:  
```console
kubectl get service -n istio-system istio-ingressgateway
```

And get the webpage:
```console
curl http://1.2.3.4
```

Although it looks exactly the same as before, under the hood, it is very different. The HTTP request  
- hit the first `LoadBalancer` (istio-ingressgateway),
- got triaged by the Istio Gateway and Virtual Service (ssl, real service to use)
  This allows for *canary* routing, sending traffic to different versions of the same app (destination rules)
  And traffic limitation
- hit the ClusterIP service (helloworld)
- hit one of the Pods
  - Hit the sidecar proxy in the Pod, additional security (ssl, mutual trust, etc)
  - Hit the helloworld application

A lot was done for you *automagically*!

### Cleaning

```console
helm delete $RELEASE
helm delete --purge istio
helm delete --purge istio-init
kubectl delete secrets -n istio-system --all
kubectl delete namespace istio-system
kubectl delete virtualservices --all
kubectl delete gateways --all
```

# Food for Thoughts

There are many more exciting projects in the Kubernetes world, one of the most active community on the planet:

- [Cilium](https://cilium.io), API-aware Cluster Network Infrastructure
- [OpenWhisk](https://openwhisk.apache.org/), open FaaS from Apache
- [Traefik](https://traefik.io), Cloud Native Router
- [Velero](https://github.com/vmware-tanzu/velero), Backup/Restore (ex Heptio Ark)
- Check the CNCF projects: https://www.cncf.io/projects, https://www.cncf.io/sandbox-projects.

Horizon? Well....

Just a year ago, it was still a tedious task to install Kubernetes and now it is a breeze. Either in the cloud with people like Amazon, Microsoft, Google, but also smaller power houses like Digital Ocean. Even in Private Cloud like OpenStack or on your own laptop with Docker for Windows/Mac or the amazing microk8s on Linux.

Kubernetes is becoming ubiquituous and it might get to the point it will actually be invisible and everywhere. We can see this with new, not so new, Amazon Lambda-like services (Function As A Service):
- https://serverless.com

All areas of computing are touched by this phenomenon. Monitoring, Security, Authentication, Networking, CI/CD, etc. Even higher paradigms are being streamlined: ChatBots, AI (Deep learning), Calculus, etc.

Application Development is changed forever...

# Presentation Notes

Run with `tmux`. Store the following in a tmuxp config:
- Screen 0: our console
- Screen 1: 
  1. Kubernetes Manually:
    + `watch -n 1 kubectl get pods,deployments,services`
  2. Istio:
    + `watch -n 1 kubectl get -n istio pods,deployments,services`
- Screen 2: Port Forwards:
  1. Prometheus:
    + `kubectl port-forward -n monitoring prometheus-prometheus-operator-prometheus-0 9090`
    + `kubectl port-forward -n monitoring $(kubectl get pods -n monitoring --selector app=grafana -o name) 3000`
    + `kubectl port-forward -n monitoring alertmanager-prometheus-operator-alertmanager-0 9093`
  2. Istio:
    + `istioctl dashboard grafana`
    + `stioctl dashboard jaeger`
    + `itioctl dashbaord kiali`

When we are done:  
```console
az group delete --name puretech-jp --yes --no-wait
```
