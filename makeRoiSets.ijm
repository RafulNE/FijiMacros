call("java.lang.System.gc");
input = getDirectory("Choose TIFF containing Directory");
output = getDirectory("Select output ROI directory");

roiManager("reset");
run("Clear Results");

list = getFileList(input);
for (i = 0; i < list.length; i++) {
    if (endsWith(list[i], ".tif")) {
        processFile(input, output, list[i]);
    }
}

function processFile(input, output, filename) {
    fullPath = input + filename;
    open(fullPath);
    run("Z Project...", "projection=[Max Intensity] all");
    run("Enhance Contrast", "saturated=0.35");
    run("Enhance Contrast", "saturated=0.35");
    run("Enhance Contrast", "saturated=0.35");

    waitForUser("Draw ROIs, then click OK");

    baseName = substring(filename, 0, lastIndexOf(filename, "."));
    saveName = "Roi_" + baseName + ".zip";
    roiManager("Save", output + saveName);

    close("*");
    roiManager("reset");
}
