# SPDX-FileCopyrightText: Andrew Hayzen <ahayzen@gmail.com>
#
# SPDX-License-Identifier: MPL-2.0

{ config, inputs, lib, options, pkgs, ... }:
{
  imports = [
    ./disko-config.nix
    inputs.nixos-hardware.nixosModules.common-cpu-intel-cpu-only
    inputs.nixos-hardware.nixosModules.common-gpu-intel
    "${inputs.nixos-hardware}/common/gpu/nvidia/pascal"
    # TODO: FUTURE: https://github.com/NixOS/nixos-hardware/pull/2150
    # inputs.nixos-hardware.nixosModules.common-gpu-nvidia-pascal
  ];

  ahayzen = {
    hostName = "desktop-scan-2017-kdab";
  };

  # Allow installation of non-free Nvidia drivers
  nixpkgs.config.allowUnfree = true;

  # Isolate display rendering to the intel iGPU leaving the nvidia card for compute
  hardware.nvidia.prime = {
    offload.enable = true;
    intelBusId = "PCI:0:2:0";
    nvidiaBusId = "PCI:1:0:0";
  };

  # Override the llama-cpp package to enable blas and vulkan together
  services.llama-cpp.package = lib.mkForce (
    inputs.nixpkgs-unstable.legacyPackages.${config.ahayzen.platform}.llama-cpp.override {
      # NOTE: force enabling blas for the CPU
      blasSupport = true;
      # NOTE: force enabling vulkan for the nvidia GPU
      vulkanSupport = true;
    }
  );

  # Tell llama.cpp which device is the vulkan target
  #
  # NOTE: index 1 for the nvidia card from `llama-cli --list-devices`
  systemd.services.llama-cpp.environment = {
    GGML_VK_VISIBLE_DEVICES = "1";
  };

  # Increase disk size for build VM
  virtualisation.vmVariant.virtualisation.diskSize = 10 * 1024;
  virtualisation.vmVariant.virtualisation.memorySize = 2 * 1024;
}
