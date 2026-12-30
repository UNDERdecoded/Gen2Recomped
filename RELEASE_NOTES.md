# Release notes

<!--
  What players read under "What's new" on the GitHub release and in the launcher's news.
  - Write in plain words, one line per change, under the game it belongs to.
  - Only what is new since the previous release is posted (scripts/release_notes.py), so the file clears itself.
  - Everything below the line NOT IN THIS RELEASE waits until it is moved above it.
-->

## Launcher

- Fixed: on some Android devices the launcher could freeze at every start. Game files left in its folder are now read once instead of at every start, and a step that froze the launcher is left out the next time, so you always get in.
- Fixed: after a crash, the screen with the orange text seemed to ignore taps. It now answers at once, shows that the app is starting, and has a clear bar to continue.

## Pokémon Colosseum and XD

- Phones and tablets with 4 GB of memory: next-gen graphics now start switched off there, and the game clears unused memory sooner, so it is less likely to be closed by Android. You can turn next-gen back on in the graphics options and it stays on. Other devices look the same as before.
- Fixed: on Android, coming back to the launcher could start importing the same GameCube disc again. The app's own copy of the disc is now removed after a finished import, which frees about 1.4 GB. Your own disc file is not touched.
- Fixed: turning the camera up or down could put it under the map, most often in Phenac City and Pyrite Town. It now stays above the ground in every town, and rises by itself where the ground behind it is higher.
- Fixed: after turning the camera far down, walking on could leave it stuck there and slow to come back up. It now answers at once.
- Fixed: the CAMERA SPEED and INVERT options also changed the camera moves the game makes by itself. They now change only your own turns.

<!-- NOT IN THIS RELEASE -->
