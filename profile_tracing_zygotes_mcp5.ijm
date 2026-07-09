call("java.lang.System.gc");

// ======================================================
// MAIN DIRECTORIES
// ======================================================
input = getDirectory("Choose Source Directory ");


// ======================================================
// RUN MODE AND SETTINGS
// ======================================================
roiModes = newArray("Draw new ROIs", "Use saved ROIs");

Dialog.create("ROI mode and analysis settings");
Dialog.addChoice("ROI mode:", roiModes, "Draw new ROIs");
Dialog.addCheckbox("Draw/use pole-to-pole line ROI?", true);
Dialog.addNumber("Rolling ball radius:", 50);
Dialog.addNumber("GFP channel in original stack:", 2);
Dialog.addNumber("RFP channel in original stack:", 1);
Dialog.addNumber("Total number of channels:", 4);
Dialog.addNumber("Puncta threshold: mean + N x SD", 2);
Dialog.addNumber("Minimum puncta size:", 0.02);
Dialog.show();

roiMode = Dialog.getChoice();
doPoleToPole = Dialog.getCheckbox();
rollingRadius = Dialog.getNumber();
gfpChannel = Dialog.getNumber();
rfpChannel = Dialog.getNumber();
nChannels = Dialog.getNumber();
thresholdSD = Dialog.getNumber();
minPunctaSize = Dialog.getNumber();

useSavedRois = false;
if (roiMode == "Use saved ROIs") {
    useSavedRois = true;
}


// ======================================================
// OUTPUT DIRECTORIES
// ======================================================
outputG = getDirectory("Choose Destination Directory for green PERIMETER profiles");
outputR = getDirectory("Choose Destination Directory for red PERIMETER profiles");
outputPuncta = getDirectory("Choose Destination Directory for GFP puncta measurements");

outputPoleG = "";
outputPoleR = "";

if (doPoleToPole) {
    outputPoleG = getDirectory("Choose Destination Directory for green POLE-TO-POLE profiles");
    outputPoleR = getDirectory("Choose Destination Directory for red POLE-TO-POLE profiles");
}

outputRois = "";
roiInputRoot = "";

if (useSavedRois) {
    roiInputRoot = getDirectory("Choose Source Directory containing saved ROI .zip files");
} else {
    outputRois = getDirectory("Choose Destination Directory for saved ROIs");
}


// ======================================================
// PROCESS FILES
// ======================================================
roiManager("reset");
run("Clear Results");

list = getFileList(input);

for (i = 0; i < list.length; i++) {
    processFile(
        input,
        outputG,
        outputR,
        outputPoleG,
        outputPoleR,
        outputPuncta,
        outputRois,
        roiInputRoot,
        list[i],
        doPoleToPole,
        useSavedRois,
        rollingRadius,
        gfpChannel,
        rfpChannel,
        thresholdSD,
        minPunctaSize
    );
}


// ======================================================
// MAIN FILE PROCESSING FUNCTION
// ======================================================
function processFile(
    input,
    outputG,
    outputR,
    outputPoleG,
    outputPoleR,
    outputPuncta,
    outputRois,
    roiInputRoot,
    filename,
    doPoleToPole,
    useSavedRois,
    rollingRadius,
    gfpChannel,
    rfpChannel,
    thresholdSD,
    minPunctaSize
) {

    a = input + filename;

    if (File.isDirectory(a)) {
        return;
    }

    open(a);
    imgName = getTitle();
    print("Processing: " + imgName);

    run("Split Channels");

    c1Stack = "C1-" + imgName;
    c2Stack = "C2-" + imgName;
    c3Stack = "C3-" + imgName;
    c4Stack = "C4-" + imgName;

    gfpStack = "C" + gfpChannel + "-" + imgName;
    rfpStack = "C" + rfpChannel + "-" + imgName;

    // ======================================================
    // RFP BACKGROUND SUBTRACTION + SUM PROJECTION
    // ======================================================
    selectWindow(rfpStack);
    run("Subtract Background...", "rolling=" + rollingRadius + " stack");
    run("Z Project...", "projection=[Sum Slices]");
    rfpProj = getTitle();
    print("RFP projection created: " + rfpProj);

    // ======================================================
    // GFP BACKGROUND SUBTRACTION + SUM PROJECTION
    // ======================================================
    selectWindow(gfpStack);
    run("Subtract Background...", "rolling=" + rollingRadius + " stack");
    run("Z Project...", "projection=[Sum Slices]");
    gfpProj = getTitle();
    print("GFP projection created: " + gfpProj);

    // ======================================================
    // PROJECT CHANNEL 3
    // ======================================================
    selectWindow(c3Stack);
    run("Z Project...", "projection=[Sum Slices]");
    c3Proj = getTitle();

    // ======================================================
    // PROJECT CHANNEL 4
    // ======================================================
    selectWindow(c4Stack);
    run("Z Project...", "projection=[Sum Slices]");
    c4Proj = getTitle();

    // ======================================================
    // CREATE COMPOSITE FOR ROI DRAWING / CHECKING
    // ======================================================
    run("Merge Channels...",
        "c1=[" + rfpProj + "] " +
        "c2=[" + gfpProj + "] " +
        "c3=[" + c3Proj + "] " +
        "c4=[" + c4Proj + "] " +
        "create keep composite");

    compositeName = getTitle();

    roiManager("reset");

    profileRoiIndex = -1;
    contourRoiIndex = -1;
    poleToPoleRoiIndex = -1;
    hasPoleToPoleRoi = false;
    category = "";

    // ======================================================
    // MODE 1: USE SAVED ROIS
    // ======================================================
    if (useSavedRois) {

        roiPath = findMatchingRoiZip(roiInputRoot, imgName);

        if (roiPath == "") {
            print("No saved ROI file found for: " + imgName + ". Skipping.");
            close("*");
            roiManager("reset");
            return;
        }

        print("Loading saved ROIs: " + roiPath);
        roiManager("Open", roiPath);

        roiCount = roiManager("Count");

        if (roiCount < 2) {
            print("Saved ROI file has fewer than 2 ROIs. Skipping: " + imgName);
            close("*");
            roiManager("reset");
            return;
        }

        profileRoiIndex = findRoiIndexByName("Perimeter");
        if (profileRoiIndex < 0) {
            profileRoiIndex = 0;
            print("Perimeter ROI name not found. Using ROI index 0.");
        }

        contourRoiIndex = findRoiIndexByName("Contour");
        if (contourRoiIndex < 0) {
            contourRoiIndex = 1;
            print("Cell contour ROI name not found. Using ROI index 1.");
        }

        if (doPoleToPole) {
            poleToPoleRoiIndex = findRoiIndexByName("Pole");
            if (poleToPoleRoiIndex < 0 && roiCount >= 3) {
                poleToPoleRoiIndex = 2;
                print("Pole-to-pole ROI name not found. Using ROI index 2.");
            }

            if (poleToPoleRoiIndex >= 0) {
                hasPoleToPoleRoi = true;
            } else {
                print("No pole-to-pole ROI found for: " + imgName);
            }
        }

        category = inferCategoryFromRoiPath(roiPath);

        if (category == "") {
            category = askCategory("Horsetail");
        }
    }

    // ======================================================
    // MODE 2: DRAW NEW ROIS
    // ======================================================
    else {

        // ======================================================
        // ROI 1: PERIMETER / PROFILE ROI
        // ======================================================
        selectWindow(compositeName);
        run("Select None");
        waitForUser("Draw PERIMETER PROFILE ROI on the composite projection, then hit OK");

        if (selectionType() == -1) {
            print("No perimeter profile ROI drawn. Skipping this image.");
            close("*");
            roiManager("reset");
            return;
        }

        roiManager("Add");
        profileRoiIndex = 0;
        roiManager("Select", profileRoiIndex);
        roiManager("Rename", "Perimeter_Profile_ROI");

        // ======================================================
        // ROI 2: CELL CONTOUR ROI FOR SEGMENTATION / PUNCTA
        // ======================================================
        selectWindow(compositeName);
        run("Select None");
        waitForUser("Now draw CELL CONTOUR ROI around the same cell, then hit OK");

        if (selectionType() == -1) {
            print("No cell contour ROI drawn. Skipping this image.");
            close("*");
            roiManager("reset");
            return;
        }

        roiManager("Add");
        contourRoiIndex = 1;
        roiManager("Select", contourRoiIndex);
        roiManager("Rename", "Cell_Contour_ROI");

        // ======================================================
        // ROI 3: OPTIONAL POLE-TO-POLE LINE ROI
        // ======================================================
        if (doPoleToPole) {
            selectWindow(compositeName);
            run("Select None");
            waitForUser("Optional: draw a LINE ROI from pole to pole of the zygote, then hit OK.\n\nIf you do not want this ROI for this cell, leave no selection and hit OK.");

            if (selectionType() != -1) {
                roiManager("Add");
                poleToPoleRoiIndex = 2;
                roiManager("Select", poleToPoleRoiIndex);
                roiManager("Rename", "Pole_to_pole_Line_ROI");
                hasPoleToPoleRoi = true;
            } else {
                print("No pole-to-pole line ROI drawn for this cell.");
            }
        }

        category = askCategory("Horsetail");

        // Save ROIs even if the cell is marked as Delete.
        saveRoiSet(outputRois, imgName, category);
    }

    // ======================================================
    // SKIP PROFILE / PUNCTA OUTPUTS IF DELETE
    // ======================================================
    if (category == "Delete") {
        print("Cell marked as Delete. ROIs were loaded/saved, but profiles and puncta measurements were not saved.");
        close("*");
        roiManager("reset");
        return;
    }

    // ======================================================
    // EXTRACT PERIMETER GFP AND RFP PROFILES
    // ======================================================
    selectWindow(gfpProj);
    roiManager("Select", profileRoiIndex);
    perimeterGfpProfile = getProfile();

    selectWindow(rfpProj);
    roiManager("Select", profileRoiIndex);
    perimeterRfpProfile = getProfile();

    // ======================================================
    // SAVE PERIMETER PROFILES
    // ======================================================
    categoryFolderG = outputG + category + File.separator;
    categoryFolderR = outputR + category + File.separator;

    if (!File.exists(categoryFolderG)) File.makeDirectory(categoryFolderG);
    if (!File.exists(categoryFolderR)) File.makeDirectory(categoryFolderR);

    saveProfileCSV(categoryFolderG + "Channel1_" + imgName + ".csv", perimeterGfpProfile);
    saveProfileCSV(categoryFolderR + "Channel2_" + imgName + ".csv", perimeterRfpProfile);

    // ======================================================
    // EXTRACT AND SAVE OPTIONAL POLE-TO-POLE GFP/RFP PROFILES
    // ======================================================
    if (doPoleToPole && hasPoleToPoleRoi) {

        selectWindow(gfpProj);
        roiManager("Select", poleToPoleRoiIndex);
        poleToPoleGfpProfile = getProfile();

        selectWindow(rfpProj);
        roiManager("Select", poleToPoleRoiIndex);
        poleToPoleRfpProfile = getProfile();

        poleFolderG = outputPoleG + category + File.separator;
        poleFolderR = outputPoleR + category + File.separator;

        if (!File.exists(poleFolderG)) File.makeDirectory(poleFolderG);
        if (!File.exists(poleFolderR)) File.makeDirectory(poleFolderR);

        saveProfileCSV(poleFolderG + "Channel1_PoleToPole_" + imgName + ".csv", poleToPoleGfpProfile);
        saveProfileCSV(poleFolderR + "Channel2_PoleToPole_" + imgName + ".csv", poleToPoleRfpProfile);
    }

    // ======================================================
    // PUNCTA QUANTIFICATION USING CELL CONTOUR ROI
    // ======================================================
    measureGfpPuncta(
        gfpProj,
        contourRoiIndex,
        outputPuncta,
        imgName,
        category,
        thresholdSD,
        minPunctaSize
    );

    close("*");
    roiManager("reset");
}


// ======================================================
// GFP PUNCTA MEASUREMENT FUNCTION
// ======================================================
function measureGfpPuncta(
    gfpProj,
    contourRoiIndex,
    outputPuncta,
    imgName,
    category,
    thresholdSD,
    minPunctaSize
) {

    // ---- Measure total cell GFP intensity inside contour ----
    selectWindow(gfpProj);
    roiManager("Select", contourRoiIndex);

    getStatistics(cellArea, cellMean, cellMin, cellMax, cellStd);
    cellIntDen = cellArea * cellMean;

    thresholdValue = cellMean + thresholdSD * cellStd;

    // ---- Duplicate full GFP projection for puncta mask ----
    selectWindow(gfpProj);
    run("Select None");
    run("Duplicate...", "title=PunctaMask");
    maskTitle = getTitle();

    // ---- Apply the contour ROI to the full-size duplicate ----
    selectWindow(maskTitle);
    roiManager("Select", contourRoiIndex);
    run("Clear Outside");

    setThreshold(thresholdValue, cellMax);
    run("Convert to Mask");

    // ---- Analyze particles on mask, redirecting measurements to GFP image ----
    run("Clear Results");
    run("Set Measurements...", "area mean integrated redirect=[" + gfpProj + "] decimal=3");

    run("Analyze Particles...",
        "size=" + minPunctaSize + "-Infinity " +
        "show=Outlines display clear");

    nPuncta = nResults;

    totalPunctaArea = 0;
    totalPunctaIntDen = 0;
    meanPunctaArea = 0;
    largestPunctumArea = 0;
    meanPunctaIntensity = 0;

    if (nPuncta > 0) {
        sumMeanIntensity = 0;

        for (p = 0; p < nPuncta; p++) {
            areaP = getResult("Area", p);
            meanP = getResult("Mean", p);
            intDenP = getResult("IntDen", p);

            totalPunctaArea = totalPunctaArea + areaP;
            totalPunctaIntDen = totalPunctaIntDen + intDenP;
            sumMeanIntensity = sumMeanIntensity + meanP;

            if (areaP > largestPunctumArea) {
                largestPunctumArea = areaP;
            }
        }

        meanPunctaArea = totalPunctaArea / nPuncta;
        meanPunctaIntensity = sumMeanIntensity / nPuncta;
    }

    punctaFraction = 0;
    areaFraction = 0;

    if (cellIntDen > 0) {
        punctaFraction = totalPunctaIntDen / cellIntDen;
    }

    if (cellArea > 0) {
        areaFraction = totalPunctaArea / cellArea;
    }

    // ---- Save one-row summary ----
    summaryPath = outputPuncta + "GFP_Puncta_Summary.csv";

    if (!File.exists(summaryPath)) {
        header = "File,Stage,Cell_Area,Cell_Mean_GFP,Cell_IntDen_GFP,Cell_SD_GFP,Threshold_SD,Threshold_Value,Min_Puncta_Size,NPuncta,Total_Puncta_Area,Mean_Puncta_Area,Largest_Punctum_Area,Mean_Puncta_Intensity,Total_Puncta_IntDen,Puncta_Fraction,Area_Fraction\n";
        File.append(header, summaryPath);
    }

    row = imgName + "," +
          category + "," +
          cellArea + "," +
          cellMean + "," +
          cellIntDen + "," +
          cellStd + "," +
          thresholdSD + "," +
          thresholdValue + "," +
          minPunctaSize + "," +
          nPuncta + "," +
          totalPunctaArea + "," +
          meanPunctaArea + "," +
          largestPunctumArea + "," +
          meanPunctaIntensity + "," +
          totalPunctaIntDen + "," +
          punctaFraction + "," +
          areaFraction + "\n";

    File.append(row, summaryPath);

    print("Saved puncta summary for: " + imgName);

    close(maskTitle);
    run("Clear Results");
}


// ======================================================
// SAVE PROFILE CSV
// ======================================================
function saveProfileCSV(path, prof) {
    s = "Position,Value\n";

    for (j = 0; j < prof.length; j++) {
        s = s + (j + 1) + "," + prof[j] + "\n";
    }

    File.saveString(s, path);
    print("Saved profile: " + path);
}


// ======================================================
// SAVE ROI SET
// ======================================================
function saveRoiSet(outputRois, imgName, category) {

    roiCategoryFolder = outputRois + category + File.separator;

    if (!File.exists(roiCategoryFolder)) {
        File.makeDirectory(roiCategoryFolder);
    }

    baseName = makeSafeName(imgName);

    roiPath = roiCategoryFolder + baseName + "_" + category + "_ROIs.zip";

    roiManager("Deselect");
    roiManager("Save", roiPath);

    print("Saved ROI set: " + roiPath);
}


// ======================================================
// FIND MATCHING SAVED ROI ZIP
// Searches:
// 1. The selected ROI source folder directly.
// 2. First-level subfolders, including stage/category folders.
// ======================================================
function findMatchingRoiZip(roiInputRoot, imgName) {

    baseName = makeSafeName(imgName);

    // First check the selected folder directly.
    roiPath = searchOneFolderForRoiZip(roiInputRoot, baseName);

    if (roiPath != "") {
        return roiPath;
    }

    // Then check first-level subfolders.
    folderList = getFileList(roiInputRoot);

    for (f = 0; f < folderList.length; f++) {

        subPath = roiInputRoot + folderList[f];

        if (File.isDirectory(subPath)) {
            roiPath = searchOneFolderForRoiZip(subPath, baseName);

            if (roiPath != "") {
                return roiPath;
            }
        }
    }

    return "";
}


// ======================================================
// SEARCH ONE FOLDER FOR MATCHING ROI ZIP
// ======================================================
function searchOneFolderForRoiZip(folderPath, baseName) {

    files = getFileList(folderPath);

    for (r = 0; r < files.length; r++) {

        candidate = files[r];
        candidatePath = folderPath + candidate;

        if (!File.isDirectory(candidatePath)) {

            isZip = endsWith(candidate, ".zip");
            containsBaseName = indexOf(candidate, baseName) >= 0;
            containsRoiTag = indexOf(candidate, "_ROIs") >= 0;

            if (isZip && containsBaseName && containsRoiTag) {
                return candidatePath;
            }
        }
    }

    return "";
}


// ======================================================
// FIND ROI INDEX BY PARTIAL NAME
// ======================================================
function findRoiIndexByName(partialName) {

    n = roiManager("Count");

    for (r = 0; r < n; r++) {
        roiManager("Select", r);
        roiName = Roi.getName();

        if (indexOf(roiName, partialName) >= 0) {
            return r;
        }
    }

    return -1;
}


// ======================================================
// INFER CATEGORY FROM ROI PATH
// Works when ROIs are saved as:
// ROI_root/Stage/image_Stage_ROIs.zip
// ======================================================
function inferCategoryFromRoiPath(roiPath) {

    categories = newArray("Horsetail", "M1", "M2", "M2l", "Spores", "Stalled", "Delete");

    for (c = 0; c < categories.length; c++) {

        cat = categories[c];

        folderToken = File.separator + cat + File.separator;
        fileToken = "_" + cat + "_ROIs.zip";

        if (indexOf(roiPath, folderToken) >= 0) {
            return cat;
        }

        if (indexOf(roiPath, fileToken) >= 0) {
            return cat;
        }
    }

    return "";
}


// ======================================================
// ASK CELL CATEGORY
// ======================================================
function askCategory(defaultCategory) {

    categories = newArray("Horsetail", "M1", "M2", "M2l", "Spores", "Stalled", "Delete");

    Dialog.create("Classify this cell");
    Dialog.addChoice("Category:", categories, defaultCategory);
    Dialog.show();

    return Dialog.getChoice();
}


// ======================================================
// MAKE SAFE NAME FOR ROI MATCHING / SAVING
// ======================================================
function makeSafeName(name) {

    s = replace(name, ".tiff", "");
    s = replace(s, ".tif", "");
    s = replace(s, ".TIF", "");
    s = replace(s, ".TIFF", "");
    s = replace(s, " ", "_");

    return s;
}