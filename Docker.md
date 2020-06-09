# Having fun with Docker

In this section, we will spend sometime with [Docker](https://www.docker.com) to run and build containers.

We will also experience a bit of the pain when you do all things manually by creating networks and other objects. So, we understand what [Kubernetes](https://kubernetes.io) does and why it helps us so nicely.

A word of caution: If you already know Docker, this section is not really for you as you will not learn much if anything here.

## Pre-requisites

Here we assume you have installed [Docker](https://www.docker.com) on your machine (Docker for Windows, Docker for Mac, snap).

If this is not the case, please follow these tutorials:  
- Windows: https://docs.docker.com/docker-for-windows/install
- MacOS: https://docs.docker.com/docker-for-mac/install
- Debian/Ubuntu: https://snapcraft.io/docker
- RedHat/Centos: https://docs.docker.com/install/linux/docker-ce/centos

To really enjoy life and make me happy, you will also install [git](https://git-scm.com), the source control manager.

## Let's Run Things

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

- `--rm` means the container will be removed after it exits,
- `-i` or `--interactive` means whatever you type on the stdin goes into the container,
- `-t` or `--tty` opens a pseudo-terminal (TeleTYpe) so UNIX signals can be sent to the container.

(You can check [Docker's Help](https://docs.docker.com/engine/reference/commandline/run/) for the gazillion options you can use).

## Where Is My Stuff?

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

Remember, you cannot remove an image if a container uses it. Even if the container is stopped.

In that case, you need to do `docker rm <container>` before running `docker rmi <image>`.

## Grow a Website

Now that we know how to run containers, let's deploy an application that has:  
- a website frontend
- a database

Since all applications will run in containers, these will have to communicate with each other. This should be done in a private network.

### Docker networks

A Docker network is a virtual network that runs over the Docker host's physical network. Containers that are started on that network are like in a LAN.

Since we will have a database server and a web frontend server, they need to be on the same network to deliver the proper user experience.

Creating a Docker network is actually very simple to do:  
```console
docker network create mynet
```

You can check the existing Docker network with:  
```console
docker network ls
```

You should get something like:  
```console
NETWORK ID    NAME    DRIVER SCOPE
4cd35f0f3c40  bridge  bridge local
420363a18201  host    host   local
515f4e40f0f7  mynet   bridge local
f3b8e366b886  none    null   local
```

You can see your new network is not alone! There are "bridge", "host", and "none".

The `DRIVER` in that list is the type of driver for each network that is created:  
- `bridge`, a driver that bridge the Docker host's NIC and gives standard networking,
- `host`, a driver that allows the containers to talk to the Docker host but not outside,
- `null`, a driver that disables networking for containers.

There are a few more drivers, but you will not see them very often.

The defaut driver when you create a network is `bridge`.

Deleting a network is as simple as:  
```console
docker network rm mynet
```

A word of caution: you can pefectly delete the core networks (bridge, host, none), nothing prevents you. Bu then you will be in a lot of trouble as many Docker apps rely on these.

Also, a network is just what the name implies. There is no smart routing, etc. Another point for Kubernetes...

### Deploy the Database

Now that we have our network, we can deploy cool stuff in there. The first container we need is the database service.

It is deceptively simple:  
```console
docker run --name db --net mynet --detach mongo
```

Not what happens after hitting enter. The Mongo DB image gets downloaded from a magic kingdom (we will see those a bit later), then a container is started on the private network we made, and detached from stdin/stdout (like a daemon or Windows Service).

After a few seconds (really, that fast!), the database is happily running:  
```console
docker ps
```

```
CONTAINER ID  IMAGE  COMMAND                 STATUS        PORTS      NAMES
c599273c6454  mongo  "docker-entrypoint.s…"  Up 9 seconds  27017/tcp  db
```

That's it! You now have a Database running.

Let's query it, just to make sure.  
Well, traditionally, people would go on Mongo's website to download a mongo client, start it querying the database.  
But, remember, you now live in the future! There is a container for that! And it is even the same Mongo Docker image!

This has the advantage of not polluting your own machine with extra bloatware, you can run and test different versions of the client/server.

Here we go:  
```console
docker run --rm -it --net mynet mongo mongo --host db test
```

A few words on the CLI arguments:
- `--rm`, means remove the container once it is stopped. By default, after being stopped, containers are left in the stopped status,
- '-i', keeps stdin connected to your shell. That way you can interact with the container directly,
- '-t', allocate a pseudo terminal (tty),
- The first `mongo` is the name of the image,
- The second `mongo` is the application to run in that image (i.e., the mongo client),
- arguments after the arguments to pass to the mongo client application.

After hitting &lt;Enter&gt;, you get some Mongo banner and information, then a mongo client prompt: "> "

Let's run some simple typical Mongo queries:  
```console
> db.getName()
test
> db.getMongo()
connection to db:27017
> db.getSession()
session { "id" : UUID("a6c08b21-af5a-43f1-b1c5-6ff993f80438") }
> ^D
```

In another shell session, if you run `docker ps`, you will see 2 active containers (at least). As shown here:  
```
CONTAINER ID IMAGE COMMAND                CREATED       PORTS     NAMES
f591ce0e57a5 mongo "docker-entrypoint.s…" 4 minutes ago 27017/tcp reverent_ellis
cf451c602c7b mongo "docker-entrypoint.s…" 6 minutes ago 27017/tcp db
```

When you enter &lt;Control-D&gt;, you exit the mongo client and terminate the container. Since we used `--rm`, the said container is also destroyed.

You can check the logs of any active or stopped container:  
```console
docker logs --follow db
```

The `--follow` option allows the log display to not stop and keep showing new log entry (like `tail -f` on Unix).


Now let's load some data into the Database:
```console
docker run --rm -t --net mynet gildas/mongo-import-northwind --host db --verbose
```

**Food for thoughts:** 
If we didn't have a _custom_ docker network, we would need to use the option `--link db`. It basically tells the new container where/how to find the Mongo DB host by linking the _db_ hostname to the container **db**. Without this, the import container would query its DNS servers to get the IP address of _db_. Chances are it would not get anywhere or worse... somewhere!

And Query it:  
```console
docker exec db mongo localhost/Northwind \
  --eval 'db.categories.find({CategoryName: "Produce"})'
```
```
MongoDB shell version v4.2.2
connecting to: mongodb://localhost:27017/Northwind?compressors=disabled&gssapiServiceName=mongodb
Implicit session: session { "id" : UUID("8de89d7d-5265-40d9-a228-e3d37fca5831") }
MongoDB server version: 4.2.2
{
  "_id" : ObjectId("5e2a6dfbb1cae03bd50a609c"),
  "CategoryID" : 7,
  "CategoryName" : "Produce",
  "Description" : "Dried fruit and bean curd",
  "Picture" : "0x......" }
```

Amazing! Ok, now let's stop the database and do something else...  
```console
docker stop db
docker rm db
```

Then, let's restart the Mongo DB container and query it again.
Er.... wait a minute.... where is the data now?!?

Well, that is a big lesson of containers. The data stored in the container, gets destroyed when the container dies and is removed.
If you want the data to persist through container lives, you have to store that data on something called a `Docker volume`.

This is a very different, but key difference from Virtual Mahnines. Data and Applications are clearly separated in the Container World. And containers are considered ephemeral, i.e. they die (and rather often).

### Docker Volumes

So, now we need the third kind of object found in the Container World: The Volume.

A volume is a bit like a "Virtual Disk" that is allocated by Docker.  
On modern deployments of Docker, instead of creating a real virtual disk, a space of the current partition is reserved. This is called an Overlay. Far more efficient in terms of storage and I/O.

Creating a volume is as simple as creating a network (in terms of CLI syntax):  
```console
docker volume create db_data
```

Similarly, `docker volume ls` will list all volumes and `docker volume rm` will destroy a volume (that is not attached to any container, of course).

Now we can start the Database and *mount* the volume where the database data should be stored:  
```console
docker run --rm --detach \
  --name db \
  --net mynet \
  --mount type=volume,source=db_data,destination=/data/db \
  mongo
```

Now, the database service will store data thinking it is on a local path, while the data goes on a `Docker Volume`.  Let's import the Northwind database there too:  
```console
docker run --rm -t --net mynet gildas/mongo-import-northwind --host db --verbose
```

When the Mongo Database container dies and is removed (try it!) the data prevails. Starting another container mounting it gives your data back.  

That concept of volumes is central to cloud computing of the modern age. Kubernetes uses it heavily (called a Persistent Volume), OpenStack, Azure, AWS, Google Cloud, etc. have this concept.
In a way you can also say that old Virtual Machine platforms had it too, but that was not so clearly defined and needed.

Now that we have a running and healthy database, let's query it fashionably!

### Deploy the Website

And for that we need a web frontend. Luckily, there is something for that: [github.com/gildas/mongo-northwind](https://github.com/gildas/mongo-northwind)

Here we go:  
```console
docker run --rm --detach \
  --name website \
  --net mynet \
  --publish 3000:3000 \
  --env DB_HOST=db \
  gildas/mongo-northwind
```

Note the new stuff:  
- `--env DB_HOST=db`, sets the given environment variable inside the container (the image will use to to connect ot the said database host),
- `--publish 3000:3000`, forwards requests sent to the Docker host server on port 3000 to the container on its port 3000.  
  `local-port:container-port` or `ip-address:local-port/container-port/protocol` (like tcp, udp)

You can now browse http://localhost:3000 and see the magic in action.

You can even query the database via a REST API:
```console
curl -sSL http://localhost:3000/api/v1/products | docker run --rm -i gildas/jq
```

On Windows, with PowerShell, you would use `Invoke-RestMethod`:  
```console
irm http://localhost:3000/api/v1/products
```

Don't forget to have a look at the website logs:
```console
docker logs --follow website | docker run --rm -i gildas/pino
```

## Build Your Own Images

In this chapter, we will use [git](https://git-scm.com) the most famous Version Control System in the ... Multiverse! We assume, you know how to use it. If not, well, type and blindly trust me, my young Padawans...

Now that we had fun with Docker images from the Open Source world, let's build our own. This section is very important when you want to deploy a custom application and is used also in the Kubernetes world.

Let's have another take at the infamous **Hello World** application and make it a web server.

Fortunately, you will not have to write this application, you can download it from https://github.com/gildas/helloworld/archive/1.0.0.zip, or event better, clone the git repository:

```console
git clone https://github.com/gildas/helloworld.git
cd helloworld
git checkout 1.0.0
```

Once you are in the source folder, you can see a typical Node.JS web server. You might think "Oh shoot [or worse]! I don't have Node.JS, yarn on my machine! I am doomed". Well, remember, we live in the future now. We will use containers even for building!

To build a Docker image, we have to describe the tasks to perform in a file called `Dockerfile`. If we look at the one from the project we get this:  
```dockerfile
FROM node:10-alpine
LABEL vendor="GENESYS, Inc."
LABEL maintainer="Gildas Cherruel <gildas.cherruel@genesys.com>"

ENV APP_ROOT /usr/local/src
WORKDIR ${APP_ROOT}

#set our node environment
ARG NODE_ENV=production
ENV NODE_ENV ${NODE_ENV}
ARG PORT=3000
ENV PORT ${PORT}

# Expose web port
EXPOSE ${PORT}

# Install application
COPY . ${APP_ROOT}/
ENV  PATH ${APP_ROOT}/node_modules/.bin:$PATH
RUN  yarn install

USER node

CMD [ "node", "server.js" ]
```

As you might have guessed, this is a declarative language:

1. You start by telling Docker the image you start `FROM`. Although you can start from scratch, you typically start with an image that is endorsed by the creators of the platform you use. Here it is `node` that is made directly by the NodeJS people.  
  You might have noticed we also give a version number (instead of nothing or `latest`) as you want to use some LTS versions. And here we use a specific version of Linux called [alpine](https://alpinelinux.org), known for its small size and frugality. Although, this is not an obligation to do so.
2. We also add some `LABEL` information since we are Good Citizens. While not mandatory, it is always a Good Thing(tm) to let people know who made this image and how to contact them in case of trouble.
3. Next step is to tell where the application will be built in the image, aka the `WORKDIR`
4. And give some customization environment variables that can be used later on to configure the container (`ARG` and `ENV`)
5. Then we `EXPOSE` the port the application will use to the outside world (without this, the container will never receive any request)
6. We `COPY` the source code into the image
7. and we install the application (`RUN yarn install`). That step will build the app and install all the stuff needed to run the website later on.
8. We tell Docker to run the app using a "harmless" user: `USER node`. This is extremely important, otherwise the container will run as the root user inside creating tons of security issues. In our case, the user `node` was created in the image `node:10`
9. Finally, we tell Docker what to run when the container is loaded. Here, our website.

Now, in the same folder, let's build the image:  
```console
docker build -t helloworld:1.0.0 .
docker tag helloworld:1.0.0 helloworld:latest
docker images helloworld
```
```
REPOSITORY  TAG     IMAGE ID      CREATED        SIZE
helloworld  1.0.0   6f39bbdae330  5 minutes ago  78.1MB
helloworld  latest  6f39bbdae330  5 minutes ago  78.1MB
```

As you can see we gave a version number to this image (we *tagged* it). The tag `latest` is added as well to tell which is the latest version. That is being a Good Citizen.

The build process should not take very long and you can see the image is fairly small. Also, nothing like nodejs, yarn, etc was installed on your computer!

An interesting fact is Docker built the image in layers. That allows Docker to load new version faster as the identical layers between versions are not downloaded again.

Let's run that image in a container and see what an amazing application we got:
```console
docker run --rm --detach \
  --name helloworld \
  --publish 3000:3000 \
  helloworld:1.0.0
```

If we do not specify a version, `latest` is assumed. Let's browse http://localhost:3000. Wow...

Now, let's stop it:  
```console
time docker stop helloworld
```

On Windows:  
```posh
Measure-Command { docker stop helloworld | Out-Default }
```

While the container really dies, you might have noticed it took quite some time.  
This is because Docker stops containers by sending the SIGTERM signal to the first process running in that container. Which means, a well written application will handle that signal and terminate gracefully.

Since we hate having bugs in our apps, we go back to the drawing board and fix it...  
```console
git checkout 2.0.0
```

Or, download and extract the link https://github.com/gildas/helloworld/archive/2.0.0.zip. But frankly, use `git`...

Let's build the new image:  
```console
docker build -t helloworld:2.0.0 .
docker tag helloworld:2.0.0 helloworld:latest
docker images
```
```
REPOSITORY  TAG     IMAGE ID      CREATED              SIZE
helloworld  2.0.0   2d077e6b8c00  About a minute ago   78.1MB
helloworld  latest  2d077e6b8c00  About a minute ago   78.1MB
helloworld  1.0.0   6f39bbdae330  5 minutes ago        78.1MB
```

Note how fast the new image is built. Docker reuses the layers that have not changed and build only what is necessary. Also, as you can see `latest` now "points" to the same id as `2.0.0`.

Let's run our new version and browse to http://localhost:3000
We should not see any difference.  
```console
docker run --rm --detach \
  --name helloworld \
  --publish 3000:3000 \
  helloworld:2.0.0
```

But, now when we stop the container, things are VERY different. It stops almost intantaneously.

You might have noticed a fairly annoying fact: While we were updating the application to the new version (2.0.0), we had to stop the container running the first version. Which means there was a downtime of a few seconds at least.
This is very difficult to solve using just Docker and is one of the areas Kubernetes shines, as we will see later.

## Publish Your Images to Registry

Last important subject on Docker for today. We have written a fantastic and amazing application and now it is time to unleash it so the world can finally enjoy the best `hello-world` ever...

In the old world, you would send DVDs, ISO images, even download links to the application.

In the Container world, we distribute application via **registries**. Basically, a registry is a big repository that stores your app and get deliver the Docker images to the docker client, Kubernetes, etc.

There are many registries that exists on Azure, AWS, Google Cloud, JFrog, etc. The most well known is the one run by the Docker folks: https://hub.docker.com

It is the ideal place for OpenSource images and can be used for private stuff as well (provided you pay, but of course).

I will use my hub's account to demonstrate this.

The first step is to tag the versions we want to store on the registry (or *push*) with the registry hostname. In the case of the Docker Hub, your docker userid is enough:  
```console
docker tag helloworld:1.0.0  gildas/helloworld:1.0.0
docker tag helloworld:2.0.0  gildas/helloworld:2.0.0
docker tag helloworld:latest gildas/helloworld:latest
docker push gildas/helloworld
```

Then if you go to my Hub's page (https://hub.docker.com/gildas), you will see the available images (you will actually see versions 3.0.0 and 4.0.0 that we will use in the Kubernetes section).

If you use a private registry, chances are you will have to login to that registry before being able to push to it:  
```console
docker tag helloworld:1.0.0  docker.acme.com/gildas/helloworld:1.0.0
docker tag helloworld:2.0.0  docker.acme.com/gildas/helloworld:2.0.0
docker tag helloworld:latest docker.acme.com/gildas/helloworld:latest
docker login https://docker.acme.com -u gildas
docker push docker.acme.com/gildas/helloworld
```

Finally, when you create a Kubernetes Cluster with Azure, AWS, or Google Cloud, you typically get a Registry that allows you to store the images for Kubernetes consumption.

## Docker Limitations

While Docker is fun and gets things done, you could see the amount of work we had to do just to run a simple web application:
- create a network,
- create a persistent storage (volume),
- build a container for the database and configure it properly,
- build a container for the frontend and configure it properly.

When we built the various helloworld versions, we saw we have some downtime during deployment.

All, work was done through the command line. It is not easy to deploy automatically that application.

Scaling horizontally is rather tedious and very manual. If the website is a success, we will need more than one container to handle the website workload.

It is quite cumbersome to add new features to the deployed application, like monitoring, encryption, etc.

After a while, many people started to write stuff to make all of this happen.

Even Docker tried it, it is/was called Docker Swarm. This little fellow had its glory days, but in the end, something better than sliced bread was created: Kubernetes!

Kubernetes has competition: [Apache Mesos](https://mesos.apache.org), [Nomad](https://www.nomadproject.io), and others. But, in my opinion, Kubernetes set the bar and won the war, period.

