# Deletes the local kind cluster and everything in it.
$ErrorActionPreference = 'Stop'
kind delete cluster --name slotwise
