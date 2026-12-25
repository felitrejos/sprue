# Light that looks real

What sixteen product photos had in common, with levels read from their pixels (0 to 255), and how
to get it in `studio.py`.

**Light**
- One large soft light does the work and one narrow light picks out an edge. Every light fades at
  its own edges, which `softbox` does.
- No face is one even tone. Across a flat laptop lid the level climbs from 57 to 185.
- Place each light where the camera sees it mirrored in the surface. Try one at a time with the
  others off.
- The dark bands on metal are the unlit room between two lights. Leave them dark.

**Edges**
- Never a black line. A small rounded edge catches the light and is often the brightest part, 245
  beside 184 on one lid. Use `bevel` on everything, at about 0.5% of the object's height.
- A seam is dark for a few pixels, then has a thin bright lip.

**Shadows**
- Darkest where things touch, then gone fast: from 53 to 194 within 1% of the picture's height.
- In light mode the shadow gives the object its shape. In dark mode the highlights do.

**Surfaces**
- Blasted metal has grain without a direction, and turned metal has fine rings around its axis.
  Roughness from 0.36 to 0.42 reads as metal, and below 0.2 as chrome.
- Metal is the obvious choice and barely takes a shadow. Matte porcelain, wood and paper look
  calmer. Paper's cut edge is lighter and rougher than its face.
- White is never 255 and black never 0. Light backgrounds in photos sit between 213 and 250.

**Lens**
- Long, straight on or up to 20 degrees above. A wide lens makes an object look like a toy.

**When it looks wrong**

| It looks | Because |
| --- | --- |
| Like plastic | The surface is too smooth and even. Raise the roughness, add grain |
| Flat, though it's metal | It has nothing to mirror. Add a large softbox where its face points |
| Pasted on | Its shadow is vague. Make it darker at the contact and shorter |
| Airbrushed | Every edge is equally soft. Keep one sharp place |
| Dirty in dark mode | It's the light render, darkened. Light it again with less ambient light |
