_: {
  profile.disk = {
    rootUUID = "740f7e37-527a-49a1-a6e8-3a81beadf96b";
    luksUUID = "80db9688-8fb5-47c6-a94f-dcb991a80e9a";
    bootUUID = "0BD6-9E8A";
  };

  boot = {
    loader.systemd-boot.configurationLimit = 3;
    # transparent_hugepage=madvise is already the kernel default, and Zen 4 has no
    # split-lock detection, so neither parameter is needed. amdgpu.sg_display=0
    # was an old Phoenix flicker workaround; re-add it if the panel flickers.
    kernelParams = [
      "nowatchdog"
    ];
    blacklistedKernelModules = [
      "sp5100_tco"
    ];
  };
}
