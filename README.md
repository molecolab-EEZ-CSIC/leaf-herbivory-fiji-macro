# Leaf Herbivory Quantification (Fiji macro)
[![DOI](https://zenodo.org/badge/github/1473282207.svg)](https://doi.org/10.5281/zenodo.24564659) 

A semi-automated Fiji/ImageJ macro to quantify leaf herbivory, expressed as the percentage of leaf area consumed, from photographs of whole leaves taken on millimetre paper.

It was developed to measure leaflet damage caused by chewing herbivores in tomato, but it is not specific to any species, treatment or experimental design: treatment, time point and leaf identifiers are free-text fields filled in by the user.

* **Macro:** `Leaf_Herbivory_Quantification.ijm`
* **Developed with:** Fiji (ImageJ 1.54p)
* **Citation:** please cite this software as https://doi.org/10.5281/zenodo.24564660 (Zenodo archive of release v1.0.0).

## How it works

For each leaflet the macro obtains three areas:

|Quantity|Definition|
|-|-|
|Reconstructed area|Area the leaflet would have had without damage, outlined manually on the original photograph|
|Remaining area|Thresholded green tissue inside that same outline|
|Consumed area|Reconstructed area − remaining area|

**% herbivory = (reconstructed area − remaining area) / reconstructed area × 100**

The leaflet outline is traced by hand, so petiole, rachis and neighbouring leaflets are excluded without having to separate them in the mask. The remaining area is measured only inside that outline.

## Requirements

* Fiji (https://fiji.sc), tested with ImageJ 1.54p.
* One photograph per whole leaf, on millimetre paper, with the leaf flattened and leaflets not overlapping. Overlapping or hidden areas cannot be recovered by the macro.
* A known distance on the paper (for example 10 squares = 10 mm) for scale calibration.

## Installation and running

1. Open Fiji.
2. Load the macro with `Plugins > Macros > Edit...` (or drag the `.ijm` file onto the Fiji window).
3. Click `Run`.

## Workflow

The macro guides you with dialog windows. Steps marked **manual** need your input.

|Step|Who|What happens|
|-|-|-|
|0|manual|Choose the CSV format; start a new session (creates a CSV with header) or continue an existing CSV|
|1|manual|Select the photograph of the whole leaf|
|2|manual|Enter treatment/group, time point and leaf ID (free text)|
|3|manual|Scale calibration: draw a line over a known distance on the paper and enter its length in mm|
|4|manual|`Color Threshold` window (HSB): adjust until **all** green tissue (leaflets and stem) is marked, using the invert button if the background is selected instead|
|4|automatic|Conversion to binary mask, closing of small gaps and despeckle|
|5|manual|Brush correction of the mask (criteria below)|
|6|manual|For each leaflet: enter its position and whether it is measurable|
|6|manual|If measurable: trace the reconstructed (undamaged) outline **on the original photograph**|
|6|automatic|Measures reconstructed area, remaining area inside the outline, consumed area and % herbivory; appends a row to the CSV|
|6|manual|Answer whether there are more leaflets on this leaf; if yes, repeat from the leaflet dialog|

## Measurement criteria

### Always trace on the original photograph

Two windows are open during the process: the original colour photograph and the binary mask (`mask_work`). The leaflet outline is always traced on the **original photograph**, never on the mask, because the midrib and the real margin are not distinguishable in the mask. The macro re-selects the correct window before each measurement, but if you click on the other window during a pause, check the title bar before tracing.

### Reconstructing the margin

* Follow the real margin where it is intact.
* Where the margin has been eaten, estimate it from the symmetry about the midrib of the same leaflet, or by comparison with homologous (same position), less damaged leaflets.
* Do not include petiole or rachis; trace the blade only.

This step is inherently subjective. For reproducibility, ideally the same person measures all images, and a subset (for example 10–15 %) is re-measured by a second observer to report inter-observer agreement.

### Correcting the mask (veins vs real feeding holes)

After thresholding, some gaps inside the blade are veins or under-segmented areas rather than damage. Before measuring, review the mask with the brush:

* **Repaint white** (intact tissue): thin gaps that follow a visible vein, and evident segmentation artefacts.
* **Leave black** (counted as consumed): any irregular gap with a chewed edge.

This is done manually on purpose. Automatic hole filling would classify real interior feeding damage as intact tissue, which is a problem when much of the damage is not at the margin.

### Non-measurable leaflets

Leaflets that are dry, curled/wrinkled or missing cannot be measured reliably from a 2D image: the projected area does not reflect the real area, and dry tissue cannot be segmented by green colour. In the macro they are recorded as **not measurable** (with the reason in `notes`) and the area columns are left empty.

**The macro does not decide how these leaflets are handled in the analysis.** Depending on the study, you may exclude them, analyse their proportion as a separate variable, or assign them a value (for example the maximum observed herbivory, on the assumption that collapse reflects severe consumption). Whatever you choose, report it in your Methods. If you assign values, also run an analysis that excludes these leaflets, because an assigned value is not a measurement and can bias the comparison between groups when collapse is more frequent in one of them.

## Output

One CSV row per leaflet. Areas are in mm², % herbivory is on a 0–100 scale.

|Column|Description|
|-|-|
|`image`|Image file name|
|`leaf_id`|Leaf identifier entered by the user|
|`leaflet_position`|Leaflet position entered by the user|
|`treatment`|Treatment/group entered by the user|
|`time_point`|Time point entered by the user|
|`measurable`|`YES` / `NO`|
|`remaining_area_mm2`|Thresholded green area inside the outline|
|`reconstructed_area_mm2`|Area of the traced undamaged outline|
|`consumed_area_mm2`|Reconstructed − remaining|
|`pct_herbivory`|Consumed / reconstructed × 100|
|`notes`|Reason when `measurable = NO` (dry/curled, missing/detached)|

Two CSV formats can be chosen at start. Keep the same format if you continue an existing file.

* **International:** comma-separated, dot as decimal separator.
* **European/Spanish Excel:** semicolon-separated, comma as decimal separator (opens directly in Excel with Spanish/European regional settings).

## Limitations

* The reconstructed outline is subjective and drives the result; report how many observers measured and, if possible, an agreement estimate.
* Scale calibration assumes millimetre paper; the unit is set to mm in the code.
* Colour thresholding is adjusted by eye for each image, so lighting and background should be as uniform as possible across photographs.
* If `Color Threshold...` behaves differently in your Fiji version, use the Macro Recorder (`Plugins > Macros > Record...`), perform the thresholding once by hand, and replace that block with the code it generates.

## Acknowledgements

The macro and this documentation were developed with assistance from an AI tool (Claude, Anthropic); the code was tested and the text reviewed by the authors.

## License

MIT. See the `LICENSE` file.
