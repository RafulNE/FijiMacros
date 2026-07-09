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

    // IMPORTANT: Enhance Contrast can modify pixel values depending on settings.
    // If you only want better viewing, prefer setMinAndMax or skip it.
    // run("Enhance Contrast", "saturated=0.35");  // consider removing

    waitForUser("Draw ROI, then hit OK");

    roiManager("reset");
    roiManager("Add");
    if (roiManager("Count") < 1) {
        print("No ROI added. Skipping.");
        close("*");
        return;
    }

    run("Split Channels");

    // After Z Project, the projection window title is usually "SUM_" + imgName
    // Split channels produces windows like "C1-SUM_<imgName>"
    channel1 = "C2-SUM_" + imgName;  // GFP
    channel2 = "C1-SUM_" + imgName;  // RFP

    // ---- Extract profiles ----
    selectWindow(channel1);
    roiManager("Select", 0);
    profile1 = getProfile();

    selectWindow(channel2);
    roiManager("Select", 0);
    profile2 = getProfile();

    // ---- Classify ----
    categories = newArray("Horsetail", "M1", "M2", "M2l", "Spores", "Stalled", "Delete");
    Dialog.create("Classify this cell");
    Dialog.addChoice("Category:", categories, "Horsetail");
    Dialog.show();
    category = Dialog.getChoice();

    if (category != "Delete") {
        categoryFolder1 = output1 + category + File.separator;
        categoryFolder2 = output2 + category + File.separator;
        if (!File.exists(categoryFolder1)) File.makeDirectory(categoryFolder1);
        if (!File.exists(categoryFolder2)) File.makeDirectory(categoryFolder2);

        // Save profiles (separately!) — no Results table involved
        saveProfileCSV(categoryFolder1 + "Channel1_" + imgName + ".csv", profile1);
        saveProfileCSV(categoryFolder2 + "Channel2_" + imgName + ".csv", profile2);

    } else {
        print("Cell marked as Delete. Profiles not saved.");
    }

    close("*");
    roiManager("reset");
}

function saveProfileCSV(path, prof) {
    // Build the entire CSV as one string, then write once.
    // This avoids File.append locking issues on Windows/network drives.

    s = "Position,Value\n";
    for (j = 0; j < prof.length; j++) {
        s = s + (j+1) + "," + prof[j] + "\n";
    }
    File.saveString(s, path);
    print("Saved: " + path);
}