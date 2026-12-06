{ lib }:
lib.mapAttrs
  (
    family: hash:
    lib.filter (line: line != "") (
      lib.splitString "\n" (
        lib.readFile (
          builtins.fetchurl {
            url = "https://www.cloudflare.com/ips-${family}/";
            sha256 = hash;
          }
        )
      )
    )
  )
  {
    v4 = "sha256-8Cxtg7wBqwroV3Fg4DbXAMdFU1m84FTfiE5dfZ5Onns=";
    v6 = "sha256-np054+g7rQDE3sr9U8Y/piAp89ldto3pN9K+KCNMoKk=";
  }
