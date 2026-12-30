# Currey website (Quarto)

## Preview
In Positron: File > Open Folder, choose this folder, open `index.qmd`, click Preview.

## Add a paper
Add its entry to `publications.bib`, then preview again. Every list and count updates itself.

Optional `keywords = {...}` in an entry (separate with commas):

| Keyword | Effect |
|---|---|
| `popgen`, `morphology`, `microbiome`, `syngnathid` | Shows it under that topic on the Research page |
| `equal-2` | Marks the first 2 authors with * as equal contributors |
| `in-press`, `in-prep`, `preprint`, `abstract` | Puts it in that section |

You are tagged as first author automatically when your name comes first.

When the bay pipefish paper is published, in its entry: remove `in-press` from the keywords,
set the year, add volume, pages and `doi`, and delete the `note` and `url` lines.

## Add images
Put a picture in the `images` folder using the file name listed in `images.qmd`
(for example `images/stickleback-head-alizarin.jpg`). It appears above its caption the next time you preview.

Field photos:
- `images/field-banner.jpg`: wide photo across the top of the About page (cropped to 3:1)
- `images/research-popgen.jpg`, `research-stickleback.jpg`, `research-microbiome.jpg`, `research-pipefish.jpg`: one per Research section
- `images/field/oregon`, `alaska`, `nepal`: every picture in a folder appears in that section of the Fieldwork page.
  The file name is the caption (`02 Seining in Coos Bay.jpg` becomes "Seining in Coos Bay"; the number sets the order).
  For a new place, make a folder and copy a section in `fieldwork.qmd`.

Aim for JPGs about 1600 pixels wide.

## Publish to GitHub Pages
1. Create a public GitHub repo and push this folder to it.
2. In the Positron terminal, from this folder: `quarto publish gh-pages`
3. Run step 2 again whenever you want to update the live site.
