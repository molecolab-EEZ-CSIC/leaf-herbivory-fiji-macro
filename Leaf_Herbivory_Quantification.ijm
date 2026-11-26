// ================================================================
// Leaf_Herbivory_Quantification.ijm
// Semi-automated quantification of leaf herbivory (% leaf area consumed)
// from photographs of whole leaves taken on millimetre paper.
// Developed with Fiji (ImageJ 1.54p).
//
// WHAT IT MEASURES (per leaflet / leaf unit)
//   reconstructed area : area the leaflet would have had without damage
//                        (outlined manually on the ORIGINAL photograph)
//   remaining area     : thresholded green tissue inside that outline
//   consumed area      : reconstructed - remaining
//   % herbivory        : consumed / reconstructed x 100
//
// WORKFLOW (the macro guides you through each step)
//   0. [manual]    New session (creates a CSV with header) or continue an existing CSV
//   1. [manual]    Select the photograph of the whole leaf
//   2. [manual]    Enter metadata: treatment, time point, leaf ID (free text)
//   3. [manual]    Scale calibration: draw a line over a known distance on the paper
//   4. [manual]    Colour threshold (HSB): mark ALL green tissue (blades + stem)
//      [automatic] Conversion to binary mask, small-gap closing and despeckle
//   5. [manual]    Brush correction of the mask (see criteria below)
//   6. Loop, once per leaflet:
//      [manual]    Enter leaflet position and whether it is measurable
//      [manual]    Trace the reconstructed (undamaged) outline on the ORIGINAL photo
//      [automatic] Measure reconstructed area, remaining area inside the same
//                  outline on the mask, consumed area and % herbivory; append to CSV
//
// CRITERIA
//   - Always trace the outline on the original colour photograph, never on the mask.
//   - Follow the intact margin; where the margin was eaten, estimate it from the
//     symmetry about the midrib or from homologous, less damaged leaflets.
//     Exclude petiole and rachis (blade only).
//   - Mask correction: repaint WHITE thin gaps that follow a visible vein or that
//     are clear segmentation artefacts; leave BLACK any irregular gap with a
//     chewed edge (real herbivory). No automatic hole filling is used, so that
//     interior feeding damage is not classified as intact tissue.
//   - Leaflets that are dry, curled/wrinkled or missing cannot be measured from a
//     2D image: record them as "not measurable". Area columns are left empty;
//     how these leaflets are treated in the analysis (excluded, analysed as a
//     separate variable, or assigned a value) is decided outside this macro and
//     must be reported.
//   - The outline is subjective: ideally the same person measures all images,
//     and a subset is re-measured by a second observer to estimate agreement.
//
// OUTPUT
//   One CSV row per leaflet. Areas in mm2, % herbivory on a 0-100 scale.
//   Two CSV formats can be chosen at start:
//     - International: comma-separated, dot as decimal separator
//     - European/Spanish Excel: semicolon-separated, comma as decimal separator
// ================================================================

// "limit" enables "Limit to threshold" in measurements, so that measuring the
// mask inside an outline only counts thresholded (green) pixels.
run("Set Measurements...", "area limit redirect=None decimal=3");

// Global flags (declared with var so that functions can read them)
var decimalComma = false;
var sep = ",";

// Formats a number according to the chosen CSV format
function fmt(x) {
    s = d2s(x, 3);
    if (decimalComma) s = replace(s, "\\.", ",");
    return s;
}

// --- 0. Results file: new session (creates CSV with header) or continue an existing one ---
Dialog.create("CSV output format");
Dialog.addChoice("Format", newArray("International (comma-separated, dot decimal)", "European/Spanish Excel (semicolon-separated, comma decimal)"));
Dialog.addMessage("Choose the format once per CSV and keep it if you continue an existing file.");
Dialog.show();
formatChoice = Dialog.getChoice();
if (startsWith(formatChoice, "European")) {
    decimalComma = true;
    sep = ";";
}

header = "image" + sep + "leaf_id" + sep + "leaflet_position" + sep + "treatment" + sep + "time_point" + sep +
         "measurable" + sep + "remaining_area_mm2" + sep + "reconstructed_area_mm2" + sep +
         "consumed_area_mm2" + sep + "pct_herbivory" + sep + "notes";

continueSession = getBoolean("Do you want to continue adding data to a CSV from a previous session?\n(If this is the first time you use the macro for this batch, choose NO)");

if (continueSession) {
    resultsFile = File.openDialog("Select the CSV from the previous session to keep adding rows");
} else {
    resultsPath = getDirectory("Select the folder where the new results CSV will be saved");
    getDateAndTime(year, month, dayOfWeek, dayOfMonth, hour, minute, second, msec);
    timeStamp = "" + year + IJ.pad(month + 1, 2) + IJ.pad(dayOfMonth, 2) + "_" + IJ.pad(hour, 2) + IJ.pad(minute, 2);
    resultsFile = resultsPath + "herbivory_results_" + timeStamp + ".csv";
    File.append(header, resultsFile); // first line of the new CSV
}

// --- 1. Open the photograph of the whole leaf ---
path = File.openDialog("Select the image of the whole leaf");
open(path);
imgTitle = getTitle();

// --- 2. Metadata (free text, filled in by the user) ---
Dialog.create("Image metadata");
Dialog.addString("Treatment / group", "");
Dialog.addString("Time point (e.g. 1 d, 7 d)", "");
Dialog.addString("Leaf ID", "");
Dialog.show();
treatment = Dialog.getString();
timePoint = Dialog.getString();
leafID = Dialog.getString();
// A separator typed inside a free-text field would split it into two CSV columns
treatment = replace(treatment, sep, "_");
timePoint = replace(timePoint, sep, "_");
leafID = replace(leafID, sep, "_");

// --- 3. Scale calibration with the millimetre paper (once per leaf image) ---
setTool("line");
waitForUser("SCALE CALIBRATION",
    "Draw a straight line over a known distance on the millimetre paper\n" +
    "(e.g. 10 squares = 10 mm). Click OK when the line is drawn.");
getLine(x1, y1, x2, y2, lineWidth);
distPix = sqrt((x2-x1)*(x2-x1) + (y2-y1)*(y2-y1));
knownDist = getNumber("Real length of the drawn line (mm):", 10);
run("Set Scale...", "distance=" + distPix + " known=" + knownDist + " unit=mm");

// --- 4. GLOBAL segmentation (once per leaf image): green tissue vs background ---
// Includes leaflets + rachis + stem; the stem is excluded later, leaflet by leaflet.
selectWindow(imgTitle);
run("Duplicate...", "title=mask_work");
run("Color Threshold...");
waitForUser("COLOUR THRESHOLD",
    "In the Color Threshold window (HSB colour space), adjust the threshold until\n" +
    "ALL green tissue (leaflets and stem) is marked in red. Do not worry about\n" +
    "including the stem: it is excluded later, leaflet by leaflet.\n" +
    "If the background is marked instead, use the button that inverts the selection.\n" +
    "Click 'Select' in that window and then OK here.");
run("Convert to Mask");
run("Close-");
run("Despeckle");

// --- 5. Manual correction of non-real gaps (veins, under-saturated threshold) ---
// Done by hand rather than with an automatic hole filling, because with heavy
// feeding there is a lot of real interior damage that an automatic fill would
// confuse with veins or artefacts.
setForegroundColor(255, 255, 255);
setTool("paintbrush");
waitForUser("MANUAL MASK CORRECTION",
    "Review the binary mask. Gaps (black) inside the blade may be:\n" +
    "(a) veins or areas badly segmented because of an under-saturated threshold, or\n" +
    "(b) real herbivory holes.\n\n" +
    "Repaint in WHITE only the gaps of type (a). Adjust the brush width in the\n" +
    "toolbar if needed. Leave in BLACK the gaps you consider real herbivory:\n" +
    "they will be counted as consumed tissue.\n\n" +
    "Click OK when you have reviewed the whole image.");

setThreshold(255, 255); // corrected binary mask: 255 = remaining green tissue

// --- 6. Loop over leaflets ---
keepGoing = true;
while (keepGoing) {

    Dialog.create("Leaflet");
    Dialog.addString("Leaflet position (e.g. terminal, lateral1_left)", "");
    Dialog.addChoice("Is it measurable?", newArray("Yes", "No - dry/curled", "No - missing/detached"));
    Dialog.show();
    leafletPos = replace(Dialog.getString(), sep, "_"); // same reason as above
    measurable = Dialog.getChoice();

    if (measurable != "Yes") {
        File.append(imgTitle + sep + leafID + sep + leafletPos + sep + treatment + sep + timePoint + sep + "NO" + sep + sep + sep + sep + sep + measurable, resultsFile);

    } else {
        // --- 6a. Trace the reconstructed outline on the ORIGINAL image ---
        // (do not include petiole/rachis: blade only)
        selectWindow(imgTitle);
        setTool("freehand");
        waitForUser("MARGIN RECONSTRUCTION",
            "Trace the outline this leaflet would have WITHOUT damage (blade only,\n" +
            "do not include the petiole/rachis). Follow the real margin where it is\n" +
            "intact; where the margin has been eaten, estimate it from the symmetry\n" +
            "about the midrib or by comparison with homologous, less damaged leaflets.\n" +
            "Close the outline (with the freehand tool, release the mouse button\n" +
            "at the starting point) and click OK.");
        selectWindow(imgTitle); // re-select: a click in another window during the pause would have changed the active window
        run("Measure");
        reconstructedArea = getResult("Area", nResults - 1);
        roiManager("reset");
        roiManager("Add"); // store the traced ROI (index 0)

        // --- 6b. Measure remaining area, RESTRICTED to that same ROI, on the mask ---
        selectWindow("mask_work"); // re-select explicitly before measuring, for the same reason
        roiManager("Select", 0);
        run("Measure"); // with "Limit to threshold" on: only pixels == 255 inside the ROI are counted
        remainingArea = getResult("Area", nResults - 1);

        // --- 6c. Calculation ---
        consumedArea = reconstructedArea - remainingArea;
        pctHerbivory = (consumedArea / reconstructedArea) * 100;

        File.append(imgTitle + sep + leafID + sep + leafletPos + sep + treatment + sep + timePoint + sep + "YES" + sep +
            fmt(remainingArea) + sep + fmt(reconstructedArea) + sep + fmt(consumedArea) + sep +
            fmt(pctHerbivory) + sep, resultsFile);
    }

    keepGoing = getBoolean("Are there more leaflets to measure on this leaf?");
}

close("mask_work");
close(imgTitle);
showMessage("Finished", "Results saved in:\n" + resultsFile);
