# Diagrams from slide decks

Read this only when a deck holds a diagram, chart or photo worth keeping (notes-build, Step 5).

- A conceptual framework (a flowchart, an org chart, a process model) →
  recreate as a Mermaid diagram (`flowchart TD`, etc.) — cleaner and more
  legible than a cropped screenshot, and it themes correctly.
- A real photo, an annotated historical image, or an actual data
  curve/graph → extract as an image rather than recreating it, since the
  specific visual *is* the content:
  ```bash
  # Check page count and whether the diagram is an embedded raster image:
  pdfinfo "<deck.pdf>" | grep -i pages
  pdfimages -list -f <page> -l <page> "<deck.pdf>"
  ```
  If `pdfimages -list` shows an embedded image on that page, extract it
  directly:
  ```bash
  pdfimages -j -f <page> -l <page> "<deck.pdf>" "${TMPDIR:-/tmp}"/extract
  ```
  If it shows no embedded image (the diagram is vector-drawn — shapes,
  curves, text boxes), render the whole page instead and crop to the
  diagram:
  ```bash
  pdftoppm -png -r 200 -f <page> -l <page> "<deck.pdf>" "${TMPDIR:-/tmp}"/page
  magick "${TMPDIR:-/tmp}"/page-<page>.png -crop <W>x<H>+<X>+<Y> +repage <output.png>
  ```
  Read the cropped result back before embedding it, to confirm the crop
  box actually captured the diagram cleanly.
- Save extracted/cropped images into a sibling `attachments/` folder next
  to the notes file, and embed with standard Markdown image syntax:
  `![<alt text>](attachments/<file>)`.
