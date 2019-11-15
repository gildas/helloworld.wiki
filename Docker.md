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
