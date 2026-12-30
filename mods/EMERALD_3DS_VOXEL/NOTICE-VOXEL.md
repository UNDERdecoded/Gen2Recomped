# Attribution

## pokeemerald-multiplatform

The voxel logic in this directory is derived from the SDL2/OpenGL voxel
renderer of `gradenGnostic/pokeemerald-multiplatform`
(`src/platform/voxel/`, commit db1cab3d2dc9f0e0a9f4a3d67983e5acf30a9a46),
whose port modifications are distributed under the MIT License:

    MIT License

    Copyright (c) 2026 pokeemerald-multiplatform contributors

    Permission is hereby granted, free of charge, to any person obtaining a
    copy of this software and associated documentation files (the "Software"),
    to deal in the Software without restriction, including without limitation
    the rights to use, copy, modify, merge, publish, distribute, sublicense,
    and/or sell copies of the Software, and to permit persons to whom the
    Software is furnished to do so, subject to the following conditions:

    The above copyright notice and this permission notice shall be included in
    all copies or substantial portions of the Software.

    THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
    IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
    FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL
    THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
    LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING
    FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER
    DEALINGS IN THE SOFTWARE.

What was reused is the *logic*: map instance construction, metatile
classification, the 512x512 metatile atlas composition and the follow camera.
Every file here that touches the GPU is written against Citro3D.

<!-- e3ds3 -->
## This mod

The text above is Emerald 3DS's `3ds_port/src/voxel/NOTICE.md`, as shipped
with it. This mod is a Lua port of Emerald 3DS (by Zallax and contributors,
<https://github.com/ZallaxDev/emerald-3ds>), used with the developer's
personal permission. Its generators and the generator data it downloads
follow `dev` 3410f93 (CC BY-NC-SA 4.0, `LICENSE-PORT.md`, Emerald 3DS's
current licence), and so does the tree art it downloads (35 pictures;
the six it fetched before are byte-identical to `dev` b198c08's, MIT,
`LICENSE-EMERALD3DS.md`); see the README's "Which Emerald 3DS this
follows". <!-- e3dsint1, e3ds12 -->
`lib/bake/recipes/added.vtree` holds the tiles, metatiles and palettes
Zallax's `patches/pokeemerald` 0097-0099 add (3410f93, CC BY-NC-SA 4.0,
`LICENSE-PORT.md`), converted from those public patches; it carries none of
the original game's bytes. <!-- e3ds5 -->
