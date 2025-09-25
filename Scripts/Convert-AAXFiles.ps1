<#
.SYNOPSIS
    Converts all .aax files in a specified directory to .m4b format using ffmpeg.

.DESCRIPTION
    This script iterates through all files with the .aax extension in the
    input directory you specify. For each file, it executes the ffmpeg command to
    remux the audio into an .m4b container without re-encoding. The original .aax file is preserved.

    For each input file, a new folder named after the file (without extension) is created in the output directory (or input directory by default), and the output .m4b file is placed inside that folder.

.PARAMETER ActivationBytes
    Your 8-character Audible activation code. This is a mandatory parameter.

.PARAMETER InputDirectory
    The directory containing .aax files to convert. This is a mandatory parameter.

.PARAMETER OutputDirectory
    Optional. The directory where output folders and files will be created. If not provided, output will be placed in the input directory.

.EXAMPLE
    .\Convert-AAXFiles.ps1 -ActivationBytes "<YourActivationBytes>" -InputDirectory "C:\Audiobooks"

    This command will find all .aax files in C:\Audiobooks and convert them using the activation bytes. Output folders and files will be created in C:\Audiobooks.

.EXAMPLE
    .\Convert-AAXFiles.ps1 -ActivationBytes "<YourActivationBytes>" -InputDirectory "C:\Audiobooks" -OutputDirectory "D:\ConvertedBooks"

    This command will find all .aax files in C:\Audiobooks and convert them using the activation bytes. Output folders and files will be created in D:\ConvertedBooks.

.NOTES
    - Requires ffmpeg.exe to be in the same directory as the script or in your system's PATH.
    - The input directory is required. The output directory is optional.
    - Output files are placed in folders named after each input file (without extension).
#>

[CmdletBinding()]
param (
    [Parameter(Mandatory = $true)]
    [string]$ActivationBytes,
    [Parameter(Mandatory = $true)]
    [string]$InputDirectory,
    [Parameter(Mandatory = $false)]
    [string]$OutputDirectory
)

# Resolve the input directory path
$targetDirectory = Resolve-Path $InputDirectory

# Resolve the output directory path (default to input directory if not provided)
if ($null -ne $OutputDirectory -and $OutputDirectory -ne "") {
    $resolvedOutputDirectory = Resolve-Path $OutputDirectory
}
else {
    $resolvedOutputDirectory = $targetDirectory
}

# Find all .aax files recursively in the target directory
$aaxFiles = Get-ChildItem -Path $targetDirectory -Filter "*.aax" -Recurse

# Check if any .aax files were found
if ($null -eq $aaxFiles -or $aaxFiles.Count -eq 0) {
    Write-Warning "No .aax files found in the specified directory: $targetDirectory"
    # Exit the script if no files are found
    return
}

# Loop through each .aax file found
foreach ($file in $aaxFiles) {
    # Get the name of the file without the extension
    $baseName = $file.BaseName

    # Get the relative path from the input directory to the file's parent directory
    $relativeParent = $file.DirectoryName.Substring($targetDirectory.Path.Length).TrimStart("\\/")

    # Build the output folder path by combining the output directory, relative parent, and baseName
    if ($relativeParent -ne "") {
        $outputFolder = Join-Path -Path $resolvedOutputDirectory -ChildPath $relativeParent
        $outputFolder = Join-Path -Path $outputFolder -ChildPath $baseName
    }
    else {
        $outputFolder = Join-Path -Path $resolvedOutputDirectory -ChildPath $baseName
    }

    # Create the output folder if it doesn't exist
    if (!(Test-Path $outputFolder)) {
        New-Item -Path $outputFolder -ItemType Directory -Force | Out-Null
    }

    # Define the output file name with the .m4b extension
    $outputFileName = "$($baseName).m4b"

    # Define the full path for the output file inside the new folder
    $outputFilePath = Join-Path -Path $outputFolder -ChildPath $outputFileName

    # Skip processing if output file already exists
    if (Test-Path $outputFilePath) {
        Write-Host "Skipping $($file.FullName): output already exists at $outputFilePath" -ForegroundColor Yellow
        continue
    }

    # Display which file is being processed
    Write-Host "Processing: $($file.Name)"

    # Construct the arguments for ffmpeg
    $ffmpegArgs = "-activation_bytes", $ActivationBytes, "-i", "`"$($file.FullName)`"", "-c", "copy", "`"$outputFilePath`""

    try {
        # Execute the ffmpeg command
        # Using Start-Process to run the command and wait for it to complete.
        # -NoNewWindow prevents a new console window from flashing for each file.
        Start-Process ffmpeg -ArgumentList $ffmpegArgs -Wait -NoNewWindow

        # Check if the output file was created successfully
        if (Test-Path $outputFilePath) {
            Write-Host "Successfully converted $($file.Name) to $($outputFileName)" -ForegroundColor Green
        }
        else {
            Write-Error "ffmpeg might have encountered an error. Output file not found for $($file.Name)."
        }
    }
    catch {
        # Catch and display any errors that occur during the process
        Write-Error "An error occurred while processing $($file.Name): $_"
    }

    Write-Host "" # Add a blank line for better readability
}

Write-Host "Conversion process finished."
