# Having more fun with Kubernetes

Here are a few words from [Brendan Burns](https://www.linkedin.com/in/brendan-burns-487aa590), one of the Kubernetes co-founders: https://www.youtube.com/watch?v=q1PcAawa4Bg.

In this section, we will deploy the application we created in the [Docker](./Docker) section with [Kubernetes](https://kubernetes.io).

At first, we will do things quite manually, so you can experience the command line and understand where things come from. And later, we will automate things more and more.

A Kubernetes Cluster is a set of hosts that deliver the Kubernetes workload. Each host is called a **node**. There are 2 types of nodes, the worker nodes (also called minions, historically) that actually perform the execution of the containerized applications; and the master nodes. The latter run on the **control plane**, a place where applications for managing the cluster itself run.

With providers like Microsoft Azure, AWS, and Google Cloud, you can get to only the worker nodes. The Control Plane is handled by the providers and is usually not even billed to you.

This allows great flexibility and you do not have to care about the hassle of Kubernetes maintenance. They even take care of upgrade the cluster for you! And have cool stuff like Node auto-scaling (which can get expensive as actual nodes can be instantiated automatically).

Here, we will use Microsoft Azure to run Kubernetes. If you prefer something else, please refer to the documentation of your cloud provider (I also added at the end of this document, the popular ones).

## Pre-requisites

If you already have a Microsoft account with Azure credits on it, then you are fine already. If not... hang on!

Then go to: https://azure.microsoft.com/en-us/free and click on "Start free". Choose to create a new account with "Create one!". While creating the account, choose "get a new email address". Warning: you will need a valid credit card to create the account. Once done, you get the equivalent of $200 USD for your trial.

Another option is to use a Google Cloud account with credits or with their free offer (https://cloud.google.com/free).

CLI Tools we use here (on top of the Kubernetes oriented tools we install later on):
- [git](https://git-scm.org)  
  The infamous Source Control Manager. You can download it from its websilte, or:
  + On Windows: `choco install git`,
  + On MacOS: `brew install git`,
  + On Ubuntu/Debian: `sudo apt install git`,
  + On RedHat/CentOS: `sudo yum install git`.
- [openssl](https://openssl.org)  
  The OpenSSL tools for creating RSA keys, Signing Requests.  
  To install it:
  + On Windows: `choco install openssl`,
  + On MacOS, Ubuntu/Debian. RedHat/CentOS: It is already installed.

## Azure Cluster Creation

First we need to create a cluster, I will use my Azure Subscription to do that.  
But you can use Amazon, Google Cloud, your laptop (Docker for Windows/Mac, microk8s on Ubuntu Linux, etc), your OpenStack.

The very first thing is to install the Azure CLI from https://docs.microsoft.com/en-us/cli/azure/install-azure-cli?view=azure-cli-latest.

If you use the right package managers for your OS, and I am sure you do, it all comes down to:

Windows:  
```posh
choco install azure-cli
```

MacOS:  
```console
brew install azure-cli
```

Ubuntu, Debian-like:  
```console
curl -sSL https://aka.ms/InstallAzureCLIDeb | sudo bash
```

Red Hat, CentOS:  
```console
sudo rpm --import https://packages.microsoft.com/keys/microsoft.asc
sudo sh -c 'echo -e "[azure-cli]
name=Azure CLI
baseurl=https://packages.microsoft.com/yumrepos/azure-cli
enabled=1
gpgcheck=1
gpgkey=https://packages.microsoft.com/keys/microsoft.asc" > /etc/yum.repos.d/azure-cli.repo'
sudo yum install azure-cli
```

Configure your CLI:  
```console
az configure --output table
```

Login your Azure account:  
```console
az login
```

And get the locations you can use:  
```console
az account list-locations -o table
```

Get the Kubernetes versions available in the region you wish to use (I will use Japan as an example):  
```console
az aks get-versions --location 'japan east' -o table
```

And create a resource group and your Kubernetes cluster (letting Azure [manage the identity](https://docs.microsoft.com/en-us/azure/aks/use-managed-identity)):  
```console
az group create --name deathstar-jp --location japaneast

time az aks create --resource-group deathstar-jp \
  --name deathstar-k8s \
  --node-count 3 \
  --kubernetes-version 1.16.9 \
  --enable-addons monitoring \
  --enable-managed-identity \
  --generate-ssh-keys
```

If you prefer using your own ServicePrincipal profile, you should create the ServicePrincipal account before:

```console
az ad sp  create-for-rbac --name deathstarServicePrincipal \
  --skip-assignment \
  -o json
```

Note down the `AppId` and the `Password` you get (you cannot retrieve the password later on) and use them when you create the Kubernetest cluster:  
```console
az group create --name deathstar-jp --location japaneast

time az aks create --resource-group deathstar-jp \
  --name deathstar-k8s \
  --node-count 3 \
  --kubernetes-version 1.16.9 \
  --enable-addons monitoring \
  --service-principal <AppId> \
  --client-secret "<Password>"
  --generate-ssh-keys
```
where `<AppId>` and `<Password>` come from the previous command.

This takes about 4 minutes on Azure Japan. At some point the cluster is avalaible:  
```console
az aks list -o table
```

```
Name          Location   ResourceGroup   KubernetesVersion   ProvisioningState   Fqdn
--------      ---------  --------------  ------------------  ------------------  --------------------------
deathstar-k8s  japaneast  deathstar-jp   1.16.9              Succeeded           xxxxxx.japaneast.azmk8s.io
```

Notice the FQDN, yes with cloud implementations, you generally get an FQDN you can use...

If you do not have the Kubectl client you can get it with: `az aks install-cli`.  

To be able to talk to the cluster, via `kubectl`, we need some credentials. With Azure this is very easy:  
```console
az aks get-credentials --resource-group deathstar-jp --name deathstar-k8s
```

Let's check the k8s nodes, so we know also which Kubernetes version we use:  

```console
kubectl get nodes
```

```
NAME                                STATUS   ROLES   AGE   VERSION
aks-agentpool-23925959-vmss000000   Ready    agent   77m   v1.15.7
aks-agentpool-23925959-vmss000001   Ready    agent   77m   v1.15.7
aks-agentpool-23925959-vmss000002   Ready    agent   77m   v1.15.7
```

When the time comes, to delete the Kubernetes cluster entirely you simply need to delete the Azure group.

```console
az group delete --name deathstar-jp --yes --no-wait
```

**Notes:**
- If you are like me and hate to type `-o table` all the time, you can change the Azure CLI output format with:  
  `az configure`

## Google Cloud Cluster Creation

Let's install [Google Cloud CLI](https://cloud.google.com/sdk/docs#install_the_latest_cloud_tools_version_cloudsdk_current_version)

Windows:
```posh
iwr https://dl.google.com/dl/cloudsdk/channels/rapid/GoogleCloudSDKInstaller.exe `
  --OutFile GoogleCloudSDKInstaller.exe

.\GoogleCloudSDKInstaller.exe
```

MacOS:  
```console
curl -sSLO https://dl.google.com/dl/cloudsdk/channels/rapid/downloads/google-cloud-sdk-295.0.0-darwin-x86_64.tar.gz
tar xf google-cloud-sdk-295.0.0-darwin-x86_64.tar.gz
cd google-cloud-sdk
./install.sh
```

Ubuntu, Debian-like:  
```console
echo "deb [signed-by=/usr/share/keyrings/cloud.google.gpg] https://packages.cloud.google.com/apt cloud-sdk main" | sudo tee -a /etc/apt/sources.list.d/google-cloud-sdk.list
sudo apt-get install apt-transport-https ca-certificates gnupg
curl https://packages.cloud.google.com/apt/doc/apt-key.gpg | sudo apt-key --keyring /usr/share/keyrings/cloud.google.gpg add -
sudo apt-get update && sudo apt-get install google-cloud-sdk
```

Red Hat, CentOS:  
```console
sudo tee -a /etc/yum.repos.d/google-cloud-sdk.repo << EOM
[google-cloud-sdk]
name=Google Cloud SDK
baseurl=https://packages.cloud.google.com/yum/repos/cloud-sdk-el7-x86_64
enabled=1
gpgcheck=1
repo_gpgcheck=1
gpgkey=https://packages.cloud.google.com/yum/doc/yum-key.gpg
       https://packages.cloud.google.com/yum/doc/rpm-package-key.gpg
EOM
yum install google-cloud-sdk
```

Once you have the CLI, you should initialize it:  
```console
gcloud init
```

## Deployments & Pods

During this course, we will use some Docker images from my hub [gildas/helloworld](https://hub.docker.com/repository/docker/gildas/helloworld). You can find the source code of the application on Github at [gildas/helloworld](https://github.com/gildas/helloworld).

To run an image on Kubernetes, we create a `Deployment`:

```console
kubectl create deployment helloworld --image=gildas/helloworld:1.0.0
```

A `Deployment` is like a manager that will ensure its team members are doing fine and work normally. In this case, a team member is a `Pod`.  
A `Deployment` is actually handled by a `ReplicaSet` will be like the team leader that ensures its team does the proper work. In other words, it maintain the number of `Pod`s for the `Deployment` within certain specifications.  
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

## Namespaces

A Kubernetes cluster is sliced into namespaces. To continue with our analogy, they are like a department where our teams live and florish.

There are a few namespaces that are created for you in a fresh cluster:  
```console
kubectl get namespaces
```

```
NAME              STATUS   AGE
default           Active   33m
kube-system       Active   33m
```

The `default` namespace is where you create your Kubernetes objects by default and the `kube-system` contains everything created by your cloud provider to run the cluster. While you can add (and probably will one day) objects in that namespace, you will need to become a full-blown Jedi... Padawans create stuff in `default` or custom namespaces only.

Depending on the cloud provider more namespaces can appear by default.

You can create your own namespaces very simply:  
```console
kubectl create namespace yavin
```

And delete them with:  
```console
kubectl delete namespace yavin
```

**Caution:** When you delete a namespace all objects within are deleted as well. While it is very useful to "undeploy" an application, it should be used with full understanding of the consequences as there is no "undo".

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

## Scale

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

To see the autoscaler in action, we need to flood the website with requests... Here is a container to do so:  
```console
docker run --rm -t gildas/wrk2 -t10 -c30 -d60 -R2000 http://52.155.117.47:8080
```

 And watch both the pods and the hpa:  
```console
watch -n 1 kubectl get all
```

Note: I was not able to generate enough traffic in my test...

## Upgrade

Now that we are successful, we started to get some feedback that our webpage is not really appealing... Time to upgrade!

Let's pretend the developers went back to their compilers and got us something a lot nicer... we received version 3.0.0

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

# Having Fun like a Pro!

Until now, we did everything manually and it was fun (wasn't it?). But this does not scale when you have to handle thousands of objects and keep track of your actions. The website and database we deployed before in Docker would be a tedious task to deply manually here as well.

Turns out, Kubernetes uses some scripting language: YAML. You can describe a full application with YAML files and simply apply them when deploying.

So, we will deploy the very same application, but using Kubernetes declarative way.

Since we already know what we would need thanks to our learning experience with Docker and previously with the hello-world on Kubernetes, know what we should build and in what order.

But before we deploy this new application, let's clean the previous one:

```console
kubectl delete horizontalpodautoscalers helloworld
kubectl delete service helloworld
kubectl delete deployment helloworld
```

Then, we should get the Kubernetes deployment scripts (they are actually stored on the same repository as the application), by clone the repository:  
```console
git clone https::/github.com/gildas/mongo-northwind.git
cd mongo-northwind
git checkout v0.0.1
```

## Persistent Volumes

The first thing is to create a Volume to host the Northwind Data.

First we need a persistent storage for our database. With Docker, we simply created a volume. With Kubernetes, we have to build a volume claim (PersistentVolumeClaim).
Because there is not only one type of volume, like in Docker, but there are many and they vary a lot from a cloud provider to another. Which means, we don't know what it takes to create, say, a 10GB disk storage. And, we do not need to know, most of the time. That can be a Microsoft Azure Block Storage, an AWS, or Google Cloud Platform.

You can deploy the YAML like this:  

```console
kubectl apply -f k8s/00-create-persistentvolumeclaim.yaml
```

And here is the actual YAML that is applied:  
```yaml
apiVersion: v1
kind: PersistentVolumeClaim
metadata:
  name: mongodb
  labels:
    app: northwind
spec:
  accessModes:
    - ReadWriteOnce
  resources:
    requests:
      storage: 10Gi
```

This is our first YAML about Kubernetes. So, let's spend some time with it (not the YAML language).

Every Kubernetes YAML starts with:  
- an `apiVersion` (which is at the moment always *v1*),
- a `kind` that describes the resource we are dealing with,
- some `metadata` that describes how to identify that resource:  
  It must have a `name` at least and optionally a `namespace`, some `labels`, and some `annotations`.  

  The `labels` section is very useful to find the resource later on.  
  If we had a lot of volumes in our cluster, you could find the one we just created by typing (provided you do not have its name):  
  ```console
  kubectl get persistentvolumeclaim --selector app=northwind
  kubectl get persistentvolumeclaim -l app=northwind
  ```

  The `selector` is basically `key=value` where `key` is one of the keys under the `labels` and `value` its value.  

  The `annotations` section is used by the implementation code of the resource or to descrive non-identifying information like monitoring, build info, release, analytics data.  

- a `spec` that tells the **state you desire** for that resource.  
  It is tightly bound to the `kind` of the resource. Its purpose is to describe the **state you desire** the resource to be in. I know, I just repeated myself... So, it must be important...  

  Basically we are not saying, there is a PersistentVolume of 10Gi, but I would like to get a PersistentVolume of 10Gi. You are declaring a desired state that Kubernetes will try to fulfill.

  That explains also why we saw before the pods being created, pending, etc as well as all other resources. That is also why it is easy to scale up, you just changed the desired state to another value and you can see the state of the ecosystem changing accordingly.

To know if it worked, you can check:

```console
kubectl describe persistentvolumeclaim mongodb
```

You will see the status (if all went well, it is `Bound`) and a serie of `Events` that tells the creation of the object.

You also get the name of the `PersistentVolume` that was created. You can then execute a `kubectl describe` on the latter.

Another way is to get the `events` of the cluster:

```console
kubectl get events
```

Note: On Unix, you can open a shell and query for the events regularly, like a dashboard:

```console
watch -n 1 kubectl get events
```

On Windows, the best is to use the internal `--watch` CLI option:  
```posh
kubectl get events --watch
```

Persistent Volumes can be of many, many different types, from a simple folder in your desktop (Kubernetes on Docker for Windows/Mac, the venerable [minikube](https://minikube.sigs.k8s.io), the excellent [microk8s](https://microk8s.io)) to vast clusters running on many hardware/software components ([Rook](https://rook.io), [Ceph](https://ceph.io)). The proper storage can even be the reason why you choose a Cloud Provider or another.

## Database Deployment

Now that we have our storage, we can deploy the database. This is done by creating a `Deployment` object. This is a very powerful object as it will create number of `Pod`s automatically via `ReplicaSet`s and make sure they run at all times.

```console
kubectl apply -f k8s/01-create-deployment-backend.yaml
```

And here is the actual YAML that is applied:  
```yaml
kind: Deployment
apiVersion: apps/v1
metadata:
  name: mongodb
  labels:
    app: northwind
    tier: backend
spec:
  replicas: 1
  selector:
    matchLabels:
      app: northwind
      tier: backend
  template:
    metadata:
      labels:
        app: northwind
        tier: backend
    spec:
      containers:
        - name: mongodb
          image: mongo
          imagePullPolicy: IfNotPresent
          ports:
            - containerPort: 27017
              protocol: TCP
              name: mongodb
          volumeMounts:
            - name: data
              mountPath: /data/db
      volumes:
        - name: data
          persistentVolumeClaim:
            claimName: mongodb
```

The `spec` section is the most interesting here:  
- we are asking for **1** replica (i.e. pod)
- the `selector` defines how the `Deployment` finds the `Pod`s to manage.
- the `template` describes how to create the `Pod`s:
  + their `metadata` with `labels` (so, the `Deployment` can find them later via its `selector`)
  + their `spec` tells the `Pod` must:
    - run **1** `container`, where its `image` comes from, its `ports`, and where to mount the volumes.
    - be attached to some `volumes` through `PersistentVolumeClaims`

There are many other `spec` properties like `restartPolicy`, upgrade `strategy`, `resources` limits (CPU, memory), `nodeSelector` to guarantee a Pod run on given nodes or its affinity (think of GPU enabled nodes and Deep Learning), etc. But, for now, we have enough to play with.

Wathing the deployment happening is very instructive:  
```console
watch -n 1 kubectl get events
```

You can also wait for the deployment to complete before doing anything else:  
```console
kubectl rollout status deployment mongodb
```

After a while, we can check the deployment:  
```console
kubectl get deployments
```
```
NAME      DESIRED   CURRENT   UP-TO-DATE   AVAILABLE   AGE
mongodb   1         1         1            1           34m
```

```sh
kubectl describe deployment mongodb
```
```yaml
Name:                   mongodb
Namespace:              default
CreationTimestamp:      Mon, 27 Jan 2020 10:52:01 +0900
Labels:                 app=northwind
                        tier=backend
Annotations:            deployment.kubernetes.io/revision=1
Selector:               app=northwind,tier=backend
Replicas:               1 desired | 1 updated | 1 total | 1 available | 0 unavailable
StrategyType:           RollingUpdate
MinReadySeconds:        0
RollingUpdateStrategy:  25% max unavailable, 25% max surge
Pod Template:
  Labels:  app=northwind
           tier=backend
  Containers:
   mongodb:
    Image:        mongo
    Port:         27017/TCP
    Host Port:    0/TCP
    Environment:  <none>
    Mounts:
      /data/db from data (rw)
  Volumes:
   data:
    Type:       PersistentVolumeClaim (a reference to a PersistentVolumeClaim in the same namespace)
    ClaimName:  mongodb
    ReadOnly:   false
Conditions:
  Type           Status  Reason
  ----           ------  ------
  Available      True    MinimumReplicasAvailable
  Progressing    True    NewReplicaSetAvailable
OldReplicaSets:  <none>
NewReplicaSet:   mongodb-bf8c5ffb9 (1/1 replicas created)
Events:
  Type    Reason             Age   From                   Message
  ----    ------             ----  ----                   -------
  Normal  ScalingReplicaSet  35m   deployment-controller  Scaled up replica set mongodb-bf8c5ffb9 to 1
```

## Database Service

In Kubernetes, Pods and the external world cannot talk to other Pods directly. In other words, there is no "route" between pods.
To receive traffic, Pods need to connect through a `Service`.

You can see a `Service` as a proxy, or reverse proxy, that tells others (outside, other pods) "Here is a hostname and a port you can connect to, I will take care of sending your traffic the proper pods".

To simplify, there are mainly 3 types of `Services`: ClusterIP, NodePort, and LoadBalancer. The first is used between pods and the third for inbound traffic. The second is a little more complex as it opens a port on the Node that runs the Pods, it is mainly used for object like DaemonSet, kube-system objects.

Now, let's add the internal service for our database:

```console
kubectl apply -f k8s/02-create-service-backend.yaml
```

And here is the actual YAML that is applied:  
```yaml
kind: Service
apiVersion: v1
metadata:
  name: mongodb
spec:
  selector:
    app:  northwind
    tier: backend
  ports:
    - name: mongodb
      port: 27017
      protocol: TCP
```

And get the information about that service:

```sh
kubectl get services
```
```
NAME         TYPE        CLUSTER-IP      EXTERNAL-IP   PORT(S)     AGE
kubernetes   ClusterIP   10.96.0.1       <none>        443/TCP     121d
mongodb      ClusterIP   10.103.137.61   <none>        27017/TCP   7s
```

```sh
kubectl describe service mongodb
```
```yaml
Name:              mongodb
Namespace:         default
Labels:            <none>
Annotations:       <none>
Selector:          app=northwind,tier=backend
Type:              ClusterIP
IP:                10.103.137.61
Port:              <unset>  27017/TCP
TargetPort:        27017/TCP
Endpoints:         10.1.0.33:27017
Session Affinity:  None
Events:            <none>
```

Wait, we never mentioned the pods in there?!? Well, no. We "selected" them (the infamous `selector` field) by their labels. This is far more powerful than pointing at a given pod, development:
- we do not need the exact type of the object that runs the code (yes, there are way more than pods and deployments)
- we can select versions, environments, etc. the more labels you have, the more flexible you can be.
- pods that need to talk to the Database do not need to know the backend they will use, where it is, etc only how to access its service. This is called "decoupling"

## Database Initialization

To initialize the database, we will use almost the same technique we used when working with docker natively.

But this time we will run the docker image inside a pod, called  a pod runner:  
```console
kubectl run import --rm -it --image gildas/mongo-import-northwind -- --host mongodb --verbose
```

Kubectl client version &lt; 1.17 will send a warning about run/generator objects being deprecated.

In case you are not familiar with that notation, pay attention to the `--` that sits by itself. It separates kubectl flags from the flags that are transmitted to the application running in the Pod.

## Website Deployment

Now, let's create the website deployment:

```console
kubectl apply -f k8s/03-create-deployment-frontend.yaml
```

```yaml
kind: Deployment
apiVersion: apps/v1
metadata:
  name: website
  labels:
    app: northwind
    tier: frontend
spec:
  replicas: 2
  selector:
    matchLabels:
      app: northwind
      tier: frontend
  template:
    metadata:
      labels:
        app: northwind
        tier: frontend
    spec:
      containers:
        - name: website
          image: gildas/mongo-northwind:0.0.1
          imagePullPolicy: IfNotPresent
          env:
            - name: DB_HOST
              value: mongodb
          ports:
            - containerPort: 3000
              protocol: TCP
          resources:
            requests:
              cpu: 200m
            limits:
              cpu: 500m
```

Here, the main difference resides in `replicas: 2`: we want to run 2 pods upon the creation of the deployment.

There is also a `env` section to give environment variables to the containers.

As for the `resources` section, let me explain that one a little later...

## Website Service

As before for the Database, we need to create a `Service` to access the frontend website. This service will be different as it will allow the outside world to use the application. In other words, we need a `LoadBalancer` service...

```console
kubectl apply -f k8s/04-create-service-frontend.yaml
```

And here is the actual YAML that is applied:  
```yaml
kind: Service
apiVersion: v1
metadata:
  name: northwind
spec:
  type: LoadBalancer
  selector:
    app:  northwind
    tier: frontend
  ports:
    - port: 80
      targetPort: 3000
```

Let's check the services:

```sh
kubectl get services
```
```
NAME         TYPE           CLUSTER-IP      EXTERNAL-IP   PORT(S)        AGE
kubernetes   ClusterIP      10.96.0.1       <none>        443/TCP        121d
mongodb      ClusterIP      10.103.137.61   <none>        27017/TCP      31m
northwind    LoadBalancer   10.108.117.68   <pending>     8080:30572/TCP 6s
```

We can see a new LoadBalancer Service that has no external IP address yet, but it is pending.  
After a few more moments you get an IP address there. That IP address can be accessed from anywhere!

Now, when you query the REST API of the service, you get stuff (the actual IP address will vary):  
```
curl http://52.156.49.252/api/v1/products | docker run --rm -i gildas/jq
```
```
[{"_id":"5cd8d2dg56674ef"..... ]
```

**Note:** Piping the results into [jq](https://stedolan.github.io/jq), allows to see JSON with colorization and proper indentation.

Don't forget to do a `kubectl logs --follow xxx` on all pods in the website to see its internal logs, so you can see your requests in action.

Finally, open http://52.156.49.252/ on your web browser, your fantastic app in Kubernetes will start cranking out results.

## Website Auto Scale

We currently use 2 Pods to handle the website. But what if the traffic fluctuates? We might need many more pods early morning and not that many at night, e.g.?

Fortunately, Kubernetes has an object for that: `HorizontalPodAutoscaler` or `hpa`.

It is an object that will monitor some resources of the pods that implement a given `Deployment` and will create or delete pods as conditions are met.

Let's add one for our website:  
```console
kubectl apply -f k8s/05-create-hpa-frontend.yaml
```

And here is the actual YAML that is applied:  
```yaml
kind: HorizontalPodAutoscaler
apiVersion: autoscaling/v2beta2
metadata:
  name: northwind
  labels:
    app: northwind
spec:
  scaleTargetRef:
    kind:       Deployment
    apiVersion: apps/v1
    name:       website
  minReplicas: 1
  maxReplicas: 5
  metrics:
    - type: Resource
      resource:
        name: cpu
        targetAverageUtilization: 50
```

There is also a very quick way to add an `HorizontalPodAutoscaler`:

```console
kubectl autoscale deployment website --min=2 --max=5 --cpu-percent=50
```

But the command line, as usual, is more limited than YAML descriptions.

For the Autoscaler to work, the pods (via the Deployment) must have a resource section in the `spec`:  
```yaml
          resources:
            requests:
              cpu: 200m
            limits:
              cpu: 500m
```

Now is the time to explain that `resources` section. It is a Good Idea(tm) to specify the resources a container can use to not overload the Kubernetes nodes. Resources are most of the time `cpu`, or `ram`. Future versions of Kubernetes might add more types.

The `limits` key is used to tell the maximum value a resource type can reach and the `requests` key to tell how much of it is needed to run the container. That is used by the Kubernetes scheduler to find an appropriate Kubernetes node.

If the resource type is `cpu`, 1 cpu is equivalent to 1 vCPU/Core for Clouds (like Azure) or 1 hyperthread on bare-metal. the value is expressed in fraction of 1 cpu: 0.5 or 500m is half of 1 cpu.

If the resource type is `ram`, the units will be bytes. You can the K, M, G, etc for powers of 10 (so 100M is 100,000,000 bytes) or the Ki, Mi, Gi, etc for powers of 2 (so 100Mi is 104,857,600 bytes).

To see the hpa in action, we need to flood the website with requests... Here is a container to do so:  
```console
docker run --rm -t gildas/wrk2 -t10 -c30 -d60 -R2000 http://52.156.49.252:8080
```
 And watch both the pods and the hpa:  
```console
watch -n 1 kubectl get all -l app=northwind,tier=frontend
```

On Windows, you would watch the pods like this:
```posh
kubectl get pods -l app=northwind,tier=frontend --watch
```
Or if you did `Install-Module Watch -Scope CurrentUser`, you can type the same command as in Linux/MacOS.

You should see the number of running pods going up during the blast and later down after (that takes a few minutes).

**Note:** Starting Kubernetest 1.17, you can set the time it takes to detect the need to scale up/down in the hpa:  
```yaml
  behavior:
    scaleup:
      stabilizationWindowSeconds: 60
    scaledown:
      stabilizationWindowSeconds: 60
```
See https://kubernetes.io/docs/tasks/run-application/horizontal-pod-autoscale/#support-for-configurable-scaling-behavior

## Rolling Updates

The REST API worked fine, but as you could see, the webpage is not looking great.
Well, guess what, we heard through the grapevine there is a new version of the the Northwind website... Version 0.5.0, so it seems!

We need to roll it out on our Kubernetes cluster... For the sake of this exercise, it is better to keep a shell/PowerShell with a watch on the pods, so we can see the application being updated in real-time. And a webpge that accesses the website regularly.

First, let's check the current version of the website:

```sh
kubectl describe deployment website
```

In the data, we can see the image: `gildas/mongo-northwind:0.0.1` which means the version is 0.0.1.

Now let's update the version we want for the deployment:

```sh
kubectl set image deployment/website \
  website=gildas/mongo-northwind:0.5.1
```

As soon as we hit enter, we can see new pods being created with the new version, and the old ones being terminated when it is safe enough.

We can check the success of the rollout by executing:

```sh
kubectl rollout status deployments/website
```

If something went wrong, like bugs in the new version or you mistyped the version or the image name, you can undo the rollout (back to what you had before):

```sh
kubectl rollout undo deployments/website
```

Just to make sure our local repository is up-to-date, we should get back on the master branch:  
```sh
git checkout master
```

This was a very simple upgrade. Some more complex scenario can be covered like blue/green (gradually send traffic to the new version) or red/black (only one version gets the traffic [Netflix, Istio]) deployments.
Kubernetes does not support these automatically, but they are still achievable with a few kubectl commands (E.g.: [blue/green deployments](https://www.ianlewis.org/en/bluegreen-deployments-kubernetes)).

## Azure Monitoring

This is where Cloud Providers offer a lot of help and tools. One of these areas is monitoring.

With Azure, we just need to give the `clusterUser` the rights to check on resources:

```yaml
apiVersion: rbac.authorization.k8s.io/v1
kind: ClusterRole
metadata:
    name: containerHealth-log-reader
rules:
    - apiGroups: ["", "metrics.k8s.io", "extensions", "apps"]
      resources:
         - "pods/log"
         - "events"
         - "nodes"
         - "pods"
         - "deployments"
         - "replicasets"
      verbs: ["get", "list"]
---
apiVersion: rbac.authorization.k8s.io/v1
kind: ClusterRoleBinding
metadata:
    name: containerHealth-read-logs-global
roleRef:
    kind: ClusterRole
    name: containerHealth-log-reader
    apiGroup: rbac.authorization.k8s.io
subjects:
- kind: User
  name: clusterUser
  apiGroup: rbac.authorization.k8s.io
```

And browse to your https://portal.azure.com inside your Kubernetes service under *Monitoring/Insights* *Monitoring/Metrics*.

## Azure Logging

Likewise, Azure allows you to read the logs of the running pods directly from the portal.

Browse to your https://portal.azure.com inside your Kubernetes service under *Monitoring/Insights* and select *Containers*, select the one you want, `website` for example, and choose *View live data*.

You will see the logs there. Magic...

Here is an example of an Insight Query:

```
KubePodInventory
| project ContainerID , Namespace , PodStatus , PodLabelJSON = parsejson(PodLabel) 
| where Namespace == "default" 
| where PodLabelJSON[0]["tier"] == "frontend"
| where PodStatus == "Running" 
| join (ContainerLog) on ContainerID 
| project TimeGenerated , LogEntry 
| order by TimeGenerated desc 
```

And if you know the details of the LogEntry, you can even get a nicer view:  
```
KubePodInventory
| project ContainerID , Namespace , PodName=Name , PodStatus , PodLabelJSON = parsejson(PodLabel) 
| where Namespace == "default" 
| where PodLabelJSON[0]["tier"] == "frontend"
| where PodStatus == "Running" 
| join (
ContainerLog 
| project TimeGenerated , ContainerID, LogEntry, LogEntryJSON = parsejson(LogEntry)
) on ContainerID 
| project TimeGenerated, PodName, Topic=LogEntryJSON["topic"], Scope=LogEntryJSON["scope"], Level=LogEntryJSON["level"], Message=LogEntryJSON["msg"], LogEntry
| order by TimeGenerated desc 
```

It's a bit of work and being used to, but it works like a charm!

# Having Way Too Much Fun!

Now that we have covered the basics, we can have even more fun with some advanced topics.

## HELM

Maintaining a plethora of YAML scripts to deploy and maintain you application is progress, but ultimately it becomes a mess. Even if you maintain them through version control (like git).

Some Microsoft folks worked on this and delivered to the Open Source community a Package Manager for Kubernetes: HELM (https://helm.sh)

### Downloading Helm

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

Helm 3.0 was released on Nov 13th and is a vast improvement over 2.x. The biggest change is the removal of the in-cluster service. That means, there is no need to "deploy" Helm in your cluster anymore.

For those in the know, who have used Helm 2.0 series, I strongly encourage you to read the [FAQ](https://helm.sh/docs/faq/) as things are simpler but also different with Helm 3.0.

Now, let's clean up our cluster:

```console
kubectl delete horizontalpodautoscalers northwind
kubectl delete service northwind
kubectl delete deployment website
kubectl delete service mongodb
kubectl delete deployment mongodb
```

Note that we did not destroy the Persistent Volume as we intent to reuse it. Of course, if you would start with helm directly, you would not have it. But, I am lazy...

First, let's deploy the good old helloworld application we deployed manually at first.

Provided you use git, get a clone from https://github.com/gildas/helloworld, or if you have it make sure to do a `git checkout master && git pull`.

Then (from https://github.com/gildas/helloworld), we will install the Helm Chart:  
```console
helm install chart/helloworld --generate-name
```

By default you are supposed to provide a release name.

Helm will make upgrades, installations, and uninstallations a lot easier as many times, the action is done via one-liners.

To upgrade to a new version of the Helm Chart, simply run:  
```console
helm upgrade lazy-baboon chart/helloworld
```

Once we are done:
```console
helm uninstall lazy-baboon
```

Similarly, the application mongo-northwind has a Helm chart and can be deployed the same way (from the app folder, do a `git checkout chart-0.1.0`):  
```console
helm install northwind mongo-northwind/chart/northwind \
  --set backend.persistence.existingClaim=mongodb
```
Remember, we did not delete the Persistent Volume we created before, so we could reuse it!

When the service gets an external IP address, open a browser against it. You should see the "ugly" webpage.

Now, upgrade the Helm release to a new version (git checkout chart-0.2.0):  
```console
helm upgrade northwind mongo-northwind/chart/northwind --reuse-values
```

To get the Helm Charts that are currently released:  
```console
helm list
```

## Prometheus

Prometheus has become over the years the de facto standard for monitoring in the Kubernetes world. It is in fact part of the [Cloud Native Computing Foundation (CNCF)](https://www.cncf.io/). Like Kubernetes, etc.

Prometheus is a monitoring and alerting platform. It's an open-source project and was written initially by SoundCloud (a Music Streaming provider).

When using Azure, you don't even have to install the Prometheus Operator, Azure Monitor handles that part. You just need to expose the Prometheus endpoint to Azure. See: https://docs.microsoft.com/en-us/azure/azure-monitor/insights/container-insights-prometheus-integration.

To expose the MongoDB metrics to Azure Metrics, you can use a Helm Chart:  
```console
helm upgrade --install northwind-monitor stable/prometheus-mongodb-exporter \
  --set serviceMonitor.enabled=false \
  --set mongodb.uri=mongodb://northwind-db
```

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

Just after installing, most of the data is empty. You can get something by generating some traffic to your HelloWorkd app:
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
helm uninstall prometheus-operator
kubectl delete crd prometheuses.monitoring.coreos.com
kubectl delete crd prometheusrules.monitoring.coreos.com
kubectl delete crd servicemonitors.monitoring.coreos.com
kubectl delete crd podmonitors.monitoring.coreos.com
kubectl delete crd alertmanagers.monitoring.coreos.com
```

## Istio

[Istio](https://istio.io) covers the tedious tasks of connecting services to each other (service mesh) in a secure fashion (handling all the mTLS and such for us), easing deployment upgrades, and adding controlability and observability.

### Preflight tasks

First, we need a Namespace for Istio:  
```console
kubectl create namespace istio-system --save-config
```

Then, let's create web credentials for Grafana and Kiali and store them in Kubernetes Secrets:  
```console
kubectl create secret generic -n istio-system grafana \
  --from-literal username=grafana \
  --from-literal passphrase=grafana
```

```console
kubectl create secret generic -n istio-system kiali \
  --from-literal username=kiali \
  --from-literal passphrase=kiali
```

Of course, in production, you would choose secure passwords, right?!?

### CLI Install

Make sure you have the `istioctl` client installed.

On Linux:  
```console
curl -sSL https://istio.io/downloadIstio | sh -
sudo install -p istio-*/bin/istioctl /usr/local/bin
```
(If you use SELinux, make sure you set the context appropriately)

On MacOS:  
```console
brew install istioctl
```

If you use ZSH for your shell you might want to install istio's command completion (change the output folder to where you put your completion scripts):  
```console
istioctl collateral --zsh -o ~/completion
source ~/completions/_istioctl
```

If you use BASH for your shell you might want to install istio's command completion (change the output folder to where you put your completion scripts):  
```console
istioctl collateral --bash -o ~/completion
source ~/completions/istioctl.bash
```

On Windows:  
```posh
choco install istioctl
```

### Istio Deployment

Now, we will configure Istio for Azure AKS:  
```console
curl -sSL https://tinyurl.com/istio-aks-yaml -o istio-aks.yaml
istioctl manifest apply -f istio-aks.yaml
```

On Windows, you would do this:  
```posh
irm https://tinyurl.com/istio-aks-yaml -OutFile istio-aks.yaml
istioctl manifest apply -f istio-aks.yaml
```

It should not take very long before all the Pods and Services are created (remember to watch the namespace with `watch -n 1 kubectl get all --namespace istio-system`).

We can check all the services that were created:  
```console
kubectl get services --namespace istio-system
```

We can see Istio installed itself (`istio-*`) and a few other services like Prometheus (metrics/monitoring), Grafana (metrics UI), Kiali (Mesh Dashboard), Jaeger/tracing/zipkin (Tracing services).

You can also see (after a few minutes) the Service `istio-gateway` has an external IP address. This is the main entry point of your apps.

We can now access the Grafana dashboard (open a separate shell):
```console
istioctl dashboard grafana
```

Similarly, you can open the dashboards for `prometheus`, `jaeger`, `kiali`, even the `Envoy` proxies running as sidecars in Pods.

#### Ugh....

Now, something ugly... and I don't have a pretty of doing it, yet.  
Kiali expects deployed application to carry an `app` and a `version` label in the metadata. Kubernetes recommends to use instead `` and ``.
Which means most of _modern_ deployments do not display correctly in Kiali. There is a debate, as we speak, about how to solve this...  
The current workaround is to tell Kiali in its configuration what labels it should expect. But I have not found yet a way to configure Kiali before the istioctl manifest is run.  
So, bear with me... here is my hack:  
```console
kubectl get configmap --namespace istio-system kiali -o yaml > istio-kiali.yaml
sed -E 's/(\\n")$/\\nistio_labels:\\n  app_label_name: app.kubernetes.io\/name\\n  version_label_name: app.kubernetes.io\/version\1/' istio-kiali.yaml > istio-kiali-patched.yaml
kubectl apply -f istio-kiali-patched.yaml
kubectl delete pod -n istio-system -l app=kiali
```

On Windows:  
```posh
kubectl get configmap --namespace istio-system kiali -o yaml > istio-kiali.yaml
(Get-Content ./istio-kiali.yaml) -replace "\\n`"$", "\nistio_labels:\n  app_label_name: app.kubernetes.io/name\n  version_label_name: app.kubernetes.io/version\n`"" | Set-Content istio-kiali-patched.yaml
kubectl apply -f istio-kiali-patched.yaml
kubectl delete pod -n istio-system -l app=kiali
```

### Application Deployment

Let's deploy our Hello World in an Istio environment.

First, we will create a new namespace and let Istio create extra stuff automatically:  
```console
kubectl create namespace northwind
kubectl label  namespace northwind istio-injection=enabled
```

And we deploy our amazing Northwind application, just the way we did before, with an old version first:  
```console
cd mongo-northwind
git checkout chart-v0.1.0
helm install northwind chart/northwind \
  --namespace northwind \
  --set frontend.service.type=ClusterIP
```

If you are watching the pods (and you should!), this time you will see they went through an intialization phase and each pod now has 2 containers running: the application and the istio-proxy (sidecar):  

```console
kubectl describe pod -n northwind -l tier=frontend
```
```yaml
Name:         northwind-website-5bb7f8b54c-zblmj
Namespace:    northwind
Labels:       app.kubernetes.io/instance=northwind
              app.kubernetes.io/name=northwind
              istio.io/rev=default
              pod-template-hash=5bb7f8b54c
              security.istio.io/tlsMode=istio
              service.istio.io/canonical-name=northwind
              service.istio.io/canonical-revision=latest
              tier=frontend
Status:       Running
Init Containers:
  istio-init:
Containers:
  northwind:
    Image:          gildas/mongo-northwind:0.0.1
  istio-proxy:
    Image:         docker.io/istio/proxyv2:1.6.1
```

Now, we need to add an Istio Gateway and an Istio Virtual Service:
```console
git ckeckout istio-v0.1.0
kubectl apply -f istio/
```

This is the content of the YAML that gets applied:  
```yaml
apiVersion: networking.istio.io/v1alpha3
kind: Gateway
metadata:
  name: northwind-gateway
  namespace: northwind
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
  name: northwind
  namespace: northwind
spec:
  hosts:
  - "*"
  gateways:
  - northwind-gateway
  http:
  - match:
    - uri:
        exact: /
    route:
    - destination:
        host: northwind
```

Let's get the Istio Ingress External IP address:  
```console
INGRESS=$(kubectl get service -n istio-system istio-ingressgateway \
  -o jsonpath='{.status.loadBalancer.ingress[0].ip}' \
)
```

And get the webpage:
```console
curl http://$INGRESS
```

Although it looks exactly the same as before, under the hood, it is very different. The HTTP request  
- hit the first `LoadBalancer` (istio-ingressgateway),
- got triaged by the Istio Gateway and Virtual Service (ssl, real service to use)
  This allows for _canary_ routing, sending traffic to different versions of the same app (destination rules)
  And traffic limitation
- hit the ClusterIP service (helloworld)
- hit one of the Pods
  - Hit the sidecar proxy in the Pod, additional security (ssl, mutual trust, etc)
  - Hit the helloworld application

A lot was done for you *automagically*!

Let's generate some traffic and look at Kiali and Grafana:  
```console
docker run --rm -t gildas/wrk2 -t10 -c30 -d60 -R200 http://$INGRESS
```

### Canary Upgrade

To be able to deploy upgrades simply, Istio must be made aware of the versions that exist currently, this is done in `DestinationRule` objects:  
```yaml
apiVersion: networking.istio.io/v1alpha3
kind: DestinationRule
metadata:
  annotations:
  name: northwind
  namespace: northwind
spec:
  host: northwind
  subsets:
  - name: production
    labels:
      app.kubernetes.io/instance:  northwind
      app.kubernetes.io/name:      northwind
```

The Istio `VirtualService` also needs to be updated correctly to reflect the current version:  
```yaml
apiVersion: networking.istio.io/v1alpha3
kind: VirtualService
metadata:
  name: northwind
  namespace: northwind
spec:
  hosts:
  - "*"
  gateways:
  - northwind-gateway
  http:
  - match:
    - uri:
        exact: /
    route:
    - destination:
        host: northwind
        subset: production
        weight: 100
EOF
```

If we still have the Helm Chart installed with the `northwind` name, everything should work normally.

Now, let's install a new Helm Chart version (note we change the Helm Release name and we disable the services as we reuse the ones from the first Helm Release):  
```console
git checkout chart-v0.3.0
helm install northwind-nextgen chart/northwind \
  --namespace northwind \
  --set frontend.service.enabled=false \
  --set backend.service.enabled=false
```

Now we can define a new subset in the `DestinationRule`:  
```yaml
apiVersion: networking.istio.io/v1alpha3
kind: DestinationRule
metadata:
  annotations:
  name: northwind
  namespace: northwind
spec:
  host: northwind
  subsets:
  - name: production
    labels:
      app.kubernetes.io/instance:  northwind
      app.kubernetes.io/name:      northwind
  - name: nextgen
    labels:
      app.kubernetes.io/instance:  northwind-nextgen
      app.kubernetes.io/name:      northwind
```

And instruct the `VirtualService` to send 50% of the traffic to the green version:
```yaml
apiVersion: networking.istio.io/v1alpha3
kind: VirtualService
metadata:
  name: northwind
  namespace: northwind
spec:
  hosts:
  - "*"
  gateways:
  - northwind-gateway
  http:
  - match:
    - uri:
        exact: /
    route:
    - destination:
        host: northwind
        subset: production
        weight: 50
    - destination:
        host: northwind-nextgen
        subset: green
        weight: 50
EOF
```

And when we are happy we can send 100% of the traffic to the new *nextgen* deployment.

In a more realistic deployment, we would have also separated the services from the first Helm Chart deployment which would have allowed us to remove the old Helm Chart when done.

This is a very simple **Canary** deployment. In real-life, we would go further and have the percentage gradually growing to the *nextgen* version. With some analysis tools to check if customers are happy with the new site, etc.
This requires more complex tools, and guess what? the community started to tackle that area as well, meet: [Flagger](https://docs.flagger.app), which is based on Istio and Helm.

Some readings about deployments:  
- [Blue/Green](https://martinfowler.com/bliki/BlueGreenDeployment.html),
- [Canary](https://martinfowler.com/bliki/CanaryRelease.html)

Although, the terms are not completely set in stone (for example, Netflix uses the term **Red/Back** as equivalent to **Blue/Green**)... Check StackOverflow!

## Knative

[Knative](https://cloud.google.com/knative) is a new platform to deploy and manage serverless applications. Its is based on [Istio](https://istio.io).  
It is also the platform used by Google [Cloud Run](https://cloud.google.com/run), their serverless service.

### Preflight tasks

For Knative to work, your Kubernetes must be at least 1.15, if this is not the case, you need to upgrade it:

```console
az aks get-upgrades --resource-group deathstar-jp --name deathstar-k8s -o json
```

Remember, to upgrade to the proper version, you cannot skip minor versions, you have to upgrade to each of them sequentially.

Example:  
```console
az aks upgrade --resource-group deathstar-jp --name deathstar-k8s --kubernetes-version 1.15.7 --yes
```

Install [Istio](https://istio.io) if needed.

### CLI Install

Let's install the Knative CLI for us to play with.

On Windows:  
```posh
irm https://storage.googleapis.com/knative-nightly/client/latest/kn-windows-amd64.exe -Outfile kn.exe
```

On macOS:  
```console
curl -sSLO https://storage.googleapis.com/knative-nightly/client/latest/kn-darwin-amd64 && \
install -p kn-darwin-amd64 /usr/local/bin/kn && \
rm -f kn-darwin-amd64
```

On Linux:
```console
curl -sSLO https://storage.googleapis.com/knative-nightly/client/latest/kn-linux-amd64 && \
sudo install -p kn-linux-amd64 /usr/local/bin/kn && \
rm -f kn-linux-amd64
```

And since, I am lazy... I want my auto-completion:  
```console
source <(kn completion zsh)
```

For bash folks:
```console
source <(kn completion bash)
```

### Knative Installation

First, let's prep some environment variables for the lazy...:  
```console
KN_VERSION=v0.15.0
KN_PATH=releases/download/$KN_VERSION
KN_BASE=https://github.com/knative
```

On Windows, just prepend each assignment with a `$` sign:
```posh
$KN_VERSION="v0.15.0"
$KN_PATH="releases/download/$KN_VERSION"
$KN_BASE="https://github.com/knative"
```

Then, we need to install Knative's Custom Resource Definitions:  
```console
kubectl apply -f $KN_BASE/serving/$KN_PATH/serving-crds.yaml
```

Then we install the core components and the Istio networking layer:  
```console
kubectl apply -f $KN_BASE/serving/$KN_PATH/serving-core.yaml
kubectl apply -f $KN_BASE/net-istio/$KN_PATH/release.yaml
kubectl apply -f $KN_BASE/serving/$KN_PATH/serving-hpa.yaml

kubectl apply -f $KN_BASE/serving/$KN_PATH/serving.yaml
```

We need to configure a proper DNS domain.  
Since we are on Azure, we will use the amazing [xip.io](http://xip.io) and the Knative people made a Kubernetes `Job` for us :  
```console
INGRESS=$(kubectl get services -n istio-system istio-ingressgateway \
  -o jsonpath='{.status.loadBalancer.ingress[0].ip}' \
)

kubectl apply -f - <<EOM
apiVersion: v1
kind: ConfigMap
metadata:
  name:      config-domain
  namespace: knative-serving
data:
  ${INGRESS}.xip.io: ""
EOM
```

At this point, our Knative is ready and eager to do its job!

### Application Deployment

Let's deploy the helloworld again, this time the Knative way (and the 2.0.0 as we know it handles Unix signals properly):  
```console
kn service create helloworld --image gildas/helloworld:2.0.0
```

That is all!

Now, let's get the FQDN to query, and let's query it:  
```console
kn service list
kn service describe helloworld

curl $(kn service describe helloworld -o jsonpath='{.status.url}')
```

On Windows the last command wold be:
```posh
irm (kn service describe helloworld -o jsonpath='{.status.url}')
```

**Note:** it is possible that the app doesn't respond if we waited too long before querying it. This is because Knative can scale down applications to 0!

If we generate a high enough traffic, we should even see the deployment being scaled up:  
```console
docker run --rm -t gildas/wrk2 -t10 -c30 -d60 -R2000 \
  $(kn service describe helloworld -o jsonpath='{.status.url}')
```

On Windows this would become:  
```posh
docker run --rm -t gildas/wrk2 -t10 -c30 -d60 -R2000 \
  (kn service describe helloworld -o jsonpath='{.status.url}')
```

The AutoScaler is configurable via a `ConfigMap`:  
```console
kubectl describe configmaps -n knative-serving config-autoscaler
```

Remember, previously, we had to create services/LoadBalancers, Deployments, Auto-scalers, etc.

You can look at what Knative created: service, deployment, etc.

### Application Update

This is where Knative shines. We are going to stay simple, but if you go to their website you will see there is a lot more!

You can keep a browser opened on the page we got earlier and have it refresh regularly (I use the [Super Simple Auto Refresh]https://chrome.google.com/webstore/detail/super-simple-auto-refresh/gljclgacfalmnebgmhknodlplmngmfpi) in Chrome).

Or just a curl and a watch on Linux:  
```console
watch -n 1 curl $(kn service describe helloworld -o jsonpath='{.status.url}')
```

Now, let's update our application and see there is no downtime on the service:  
```console
kn service update helloworld --image gildas/helloworld:5.0.0
```

## Weave Scope

To see you Kubernetes cluster in a more graphical environment, there are many tools from the original [Kubernetes Dashboard](https://github.com/kubernetes/dashboard) to more modern tools and Cloud Provider very own dashboards.

Here is a nice one, I found out (only) recently:  
```console
kubectl apply -f "https://cloud.weave.works/k8s/scope.yaml?k8s-version=$(kubectl version | base64 | tr -d '\n')"
kubectl port-forward -n weave "$(kubectl get -n weave pod --selector=weave-scope-component=app -o jsonpath='{.items..metadata.name}')" 4040
```

We can use a `port-forward` here to check the dashboard. This means you access Weave Scope by pointing your browser to http://localhost:4040.

## Role Based Access Control

Also called RBAC, it appeared in Kubernetes 1.6 as a beta feature.

It became obvious overtime that Kubernetes had some security issues since with a given set of credentials, you could basically do whatever you wanted to the entire cluster.

Not cool...

And RBAC was born...

RBAC is the way to say **who** can do **what** on a cluster or, even, a _namespace_ resource.

A **Role** basically defines an association of a  _verb_ (GET, LIST, DELETE) and a noun __Pods__, __Volumes__, etc.

A **Role** can operate at the Cluster Level, e.g. `cluster-admin`. It is called a **ClusterRole**.

Once **Role**s are created, they need to be _bound_ to **account**s or **group**s of accounts. The binding is called a **RoleBinding** or a **ClusterRoleBinding** for **ClusterRole**s. Typical roles are: cluster-admin, admin, edit, view.

A _User_ account will be managed outside of Kubernetes, like a Google Account, a Keystone Account (OpenStack), an Active Directory Account.

A _Service_ account is managed inside of Kubernetes and is used by Kubernetes processes that run in Pods.

To check if your account can do something you can type:  
```console
kubectl auth can-i create deployments
```
Add `--namespace` to check in a particular namespace.

Administrators can even check other accounts:  
```console
kubectl auth can-i create deployments --as bob
```

Let's dive in and create an environment where some users are admins and others can only view things.

Let's create a namespace as our sandbox:  
```console
kubectl create namespace secret-stuff
```

And let's add a secret in there:  
```console
kubectl create secret generic dont-touch-this \
  --namespace    secret-stuff \
  --from-literal password=SuperSecret
```

First, let's create a Role for accounts that can consult Pods in the `secret-stuff` namespace:

```console
kubectl create role secret-reader \
  --verb      get,list,watch \
  --resource  secrets \
  --namespace secret-stuff
```

Now, let's create a new Kubernetes account for Bob, which starts with getting a certificate:  
  - Create a new RSA key:  
    ```console
    openssl genrsa -out bob.key 2048
    ```
  - Create the Certificate Signing Request:  
    ```console
    openssl req -new \
      -key bob.key \
      -out bob.csr \
      -subj "/CN=bob/O=acme"
    ```
  - Upload the Certificate Signing Request to Kubernetes:  
    ```console
    kubectl apply -f - <<EOM
    kind: CertificateSigningRequest
    apiVersion: certificates.k8s.io/v1beta1
    metadata:
      name: bob-csr
    spec:
      groups:
        - system:authenticated
      request: $(cat ./bob.csr | base64 | tr -d '\n')
      usages:
        - digital signature
        - key encipherment
        - server auth
        - client auth
    EOM
    ```
  - Sign the Certificate Signing Request in Kubernetes (done by someone that is allowed to approve [i.e. is bound to the ClusterRole `csr-approver`]):  
    ```console
    kubectl certificate approve bob-csr
    ```
  - Get the Certificate:  
    ```console
    kubectl get csr bob-csr -o jsonpath='{.status.certificate}' |\
      base64 --decode > bob.crt
    ```
  - For the X509 certificate junkies, you can have a look at it:  
    ```console
    openssl x509 -in ./bob.crt -noout -text
    ```
  - Create new credentials in the local Kubernetes configuration:  
    ```console
    kubectl config set-credentials bob@deathstar-k8s \
      --client-certificate bob.crt \
      --client-key         bob.key
    ```
  - Create a new context for Bob in the local Kubernetes configuration:  
    ```console
    kubectl config set-context bob-context \
      --cluster   deathstar-k8s \
      --namespace secret-stuff \
      --user      bob@deathstar-k8s
    ```

we can check the contexts available to us:  
```console
kubectl config get-contexts
kubectl config view
```
And even use the new context:  
```console
kubectl config use-context bob-context
```

As you can see all `kubectl` commands will now execute in Bob's context, i.e. as Bob.

Just to see RBAC in action, let's try to read the secrets:
```console
kubectl get secrets
Error from server (Forbidden): secrets is forbidden: User "bob" cannot list resource "secrets" in API group "" in the namespace "secret-stuff"
```

And, well, we cannot!

Finally, let's bind the `secret-reader` role to Bob:  
```console
kubectl config use-context deathstar-k8s
kubectl create rolebinding bob-secret-reader \
  --role      secret-reader \
  --user      bob \
  --namespace secret-stuff
```

Now, let's query again:  
```console
kubectl config use-context bob-context
kubectl get secrets
```

And we should get a list of secrets, the secret will be read:  
```console
kubectl get secrets dont-touch-this -o yaml
kubectl get secrets dont-touch-this -o jsonpath='{.data.password}' |\
  base64 --decode
```

Clean up:  
```console
kubectl delete namespace secret-stuff
kubectl config unset contexts.bob-context
kubectl config unset users.bob@deathstar-k8s
```
