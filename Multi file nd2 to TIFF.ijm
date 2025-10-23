/*
 * Multi-Folder ND2 Export Macro (Safe for Windows paths)
 * Original: Olivier Burri @ EPFL
 * Modified by ChatGPT for nested folder support & path safety
 */

// ============ USER SETTINGS ============
extension = "nd2";                  // File extension to process
is_save_individual_planes = false; // true = save individual planes, false = save stack
pad = 3;                            // Padding for image sequence names (e.g. 001, 002)
// =======================================


// -------- Start Macro --------
mainDir = getDirectory("Choose the PARENT directory containing subfolders with "+extension+" files.");
subDirs = getFileList(mainDir);

for (d = 0; d < subDirs.length; d++) {
    currentSubDir = mainDir + subDirs[d];
    if (File.isDirectory(currentSubDir)) {
        print("Processing folder: " + currentSubDir);
        processFolder(currentSubDir);
    }
}
showMessage("Done!", "All subfolders processed.");


// -------- Process Each Subfolder --------
function processFolder(dir) {
    files = getFileList(dir);
    setBatchMode(true);
    k = 0;
    n = 0;

    run("Bio-Formats Macro Extensions");

    for (f = 0; f < files.length; f++) {
        if (endsWith(files[f], "." + extension)) {
            k++;
            id = dir + files[f];
            Ext.setId(id);
            Ext.getSeriesCount(seriesCount);
            print(seriesCount + " series in " + id);
            n += seriesCount;

            // Get base name safely
            rawBaseName = substring(files[f], 0, lastIndexOf(files[f], "." + extension));
            baseName = replace(rawBaseName, "[^a-zA-Z0-9_\\-]", "_"); // sanitize

            for (i = 0; i < seriesCount; i++) {
                run("Bio-Formats Importer", "open=[" + id + "] color_mode=Default view=Hyperstack stack_order=XYCZT series_" + (i+1));
                fullName = getTitle();

                // Build output filename safely
                outputFileName = baseName + "_series" + (i+1) + ".tif";
                outputFileName = replace(outputFileName, "[^a-zA-Z0-9_\\-\\.]", "_");

                // Save in a central Export folder
                exportDir = dir + File.separator + "Exported";
                File.makeDirectory(exportDir);
                outputPath = exportDir + File.separator + outputFileName;

                print("Saving to: " + outputPath);
                selectWindow(fullName);
                saveAs("tiff", outputPath);
                run("Close All");
            }
        }
    }

    Ext.close();
    setBatchMode(true);
    print("Done with " + k + " files and " + n + " series in folder: " + dir);
}


// -------- Helper for Plane Export --------
function getSaveString(pad) {
    str = "";
    getDimensions(x, y, c, z, t);
    if (t > 1)  str += "t_" + IJ.pad(1, pad);
    if (z > 1)  str += "z_" + IJ.pad(1, pad);
    if (c > 1)  str += "c_" + IJ.pad(1, pad);
    return str;
}
