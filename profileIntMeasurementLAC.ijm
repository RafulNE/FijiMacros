call("java.lang.System.gc");

input = getDirectory("Choose Source Directory ");
output1 = getDirectory("Choose Destination Directory for green profiles");
output2 = getDirectory("Choose Destination Directory for red profiles");

roiManager("reset");
run("Clear Results");

list = getFileList(input);

for (i = 0; i < list.length; i++) {
    processFile(input, output1, output2, list[i]);
}

function processFile(input, output1, output2, filename) {
    a = input + filename;
    open(a);
    imgName = getTitle();
    print("Processing: " + imgName);

    run("Z Project...", "projection=[Sum Slices]");
    run("Enhance Contrast", "saturated=0.35");
    waitForUser("Draw ROI, then hit OK");

    roiManager("Add");
    roiCount = roiManager("Count");
    print("Number of ROIs: " + roiCount);

    run("Split Channels");
    channel1 = "C2-SUM_" + imgName;
    channel2 = "C3-SUM_" + imgName;

    // Process Channel 1
    selectWindow(channel1);
    roiManager("Select", 0);
    run("Clear Results"); // Clear results to ensure fresh start
    profile1 = getProfile();
    print("Channel 1 profile length: " + profile1.length);
    for (j = 0; j < profile1.length; j++) {
        setResult("Value", j, profile1[j]);
    }
    updateResults();
    saveAs("Results", output1 + "Channel1_" + imgName + ".csv"); // Ensure unique filename

    // Process Channel 2
    selectWindow(channel2);
    roiManager("Select", 0);
    run("Clear Results"); // Clear results again before saving new set
    profile2 = getProfile();
    print("Channel 2 profile length: " + profile2.length);
    for (k = 0; k < profile2.length; k++) {
        setResult("Value", k, profile2[k]);
    }
    updateResults();
    saveAs("Results", output2 + "Channel2_" + imgName + ".csv"); // Ensure unique filename

    close("*"); // Close all to avoid any confusion in the next iteration
    roiManager("reset");
}
