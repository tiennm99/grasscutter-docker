# Known issues

- **Game data is third-party.** The images repackage NotThorny's AIO archives
  as published. Missing content and gameplay bugs come from those builds.
- **Archives can change upstream.** If NotThorny re-uploads an archive, its
  sha256 no longer matches `variants.json`, and that tag's build fails until
  the entry is updated.
- **Large images.** Each tag is about 0.6 GB to download and 3 GB on disk.
