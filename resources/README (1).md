# Android icon and splash resources

Binary image assets are intentionally not included.

You must provide your own logo/icon artwork.

A normal Capacitor asset workflow is:

1. Create a resources directory in the repository.
2. Add a high-resolution square application icon source.
3. Add a splash source image if desired.
4. Install the official Capacitor assets utility as a development dependency.
5. Generate Android resources.
6. Commit the generated native resources only if you choose to keep android/ in source control.

Example development command:

    npm install --save-dev @capacitor/assets

Then follow the current @capacitor/assets documentation for the source filenames and generation command supported by the installed version.

Do not use a production logo that you do not own or have permission to distribute.

No icon, splash PNG, adaptive-icon binary, keystore or other binary asset is fabricated by this project.
