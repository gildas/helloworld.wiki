#! /usr/bin/env bash

NOOP=
#NOOP=:
IMAGES=(hello-world gildas/helloworld helloworld gildas/mongo-northwind gildas/wrk2 gildas/jq gildas/pino gildas/curl node alpine ubuntu)

for image in ${IMAGES[@]}; do
  containers=( $(docker ps --filter ancestor=$image --quiet) )
  if [[ ${#containers[@]} > 0  ]]; then
    echo 'Stopping ${#containers[@]} containers running $image'
    $NOOP docker container stop ${containers[@]}
    $NOOP docker container rm   ${containers[@]}
  fi
  $NOOP docker images $image --quiet | xargs docker image rm {}
done
docker image prune --force
[[ -n $(docker volume  ls | grep db_data) ]] && docker volume rm db_data
[[ -n $(docker network ls | grep mynet) ]] && docker network rm mynet

exit 0
