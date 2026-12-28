{ ... }:
{
  nixpkgs.overlays = [
    (final: prev: {
      pythonPackagesExtensions = prev.pythonPackagesExtensions ++ [
        (pyFinal: pyPrev: {
          pykeepass = pyPrev.pykeepass.overridePythonAttrs { doCheck = false; };
        })
      ];
    })
  ];
}
