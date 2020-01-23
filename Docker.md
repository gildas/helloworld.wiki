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

### Deploy the Database

### Docker Volumes

### Deploy the website

## Build Your Own Images

## Publish Your Images

## Limitations

While Docker is fun and gets things done, you could see the amount of work we had to do just to run a simple web application.

All, work was done through the command line. It is not easy to deploy automatically that application.
After a while, many people started to write stuff to make this happen.

Even Docker tried it, it is/was called Docker Swarm. This little fellow had its glory days, but in the end, something better than sliced bread was created: Kubernetes!

