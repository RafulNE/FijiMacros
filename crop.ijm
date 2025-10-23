call("java.lang.System.gc");

inputImg = getDirectory("Choose Source Image Directory ");
inputRoi = getDirectory("Choose Source ROI Directory ");
output = getDirectory("Choose Destination Directory ");

inlist = getFileList(inputImg);
roiManager("reset");

for (j = 0; j < inlist.length; j++) {
    imageName = inlist[j];

    if (endsWith(imageName, ".tif")) {
        baseName = substring(imageName, 0, lastIndexOf(imageName, "."));
        roiFile = "Roi_" + baseName + ".zip";
        
        if (File.exists(inputRoi + roiFile)) {
            print("Matched: " + imageName + " <--> " + roiFile);

            open(inputImg + imageName);
            openImg = getTitle();
            roiManager("Open", inputRoi + roiFile);

            totalcount = roiManager("count");

            for (i = 0; i < totalcount; i++) {
                selectWindow(openImg);
                roiManager("Select", i);
                run("Duplicate...", "duplicate");
                setBackgroundColor(0, 0, 0);
                run("Enhance Contrast", "saturated=0.35");
                run("Enhance Contrast", "saturated=0.35");

                savename = output + baseName + "_roi" + (i + 1);
                saveAs("Tiff", savename + ".tif");
            }

            close("*");
            roiManager("reset");
        } else {
            print("No ROI file found for: " + imageName);
        }
    }
}
