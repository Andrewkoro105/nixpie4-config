#!/bin/sh

git add .
sudo nixos-rebuild test --flake /etc/nixos/
