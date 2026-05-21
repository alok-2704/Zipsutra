import os
import sys
import subprocess
import shutil


def get_quality_setting(percent: int) -> str:
    if percent >= 90:
        return "/screen"
    elif percent >= 70:
        return "/ebook"
    elif percent >= 40:
        return "/printer"
    else:
        return "/prepress"


def compress_pdf(input_path: str, output_path: str, percent: int) -> int:
    quality = get_quality_setting(percent)

    # Windows uses gswin64c, Linux uses gs.
    gs_command = shutil.which("gs") or shutil.which("gswin64c")

    if not gs_command:
        raise RuntimeError("Ghostscript executable not found.")

    command = [
        gs_command,
        "-sDEVICE=pdfwrite",
        "-dCompatibilityLevel=1.4",
        "-dDetectDuplicateImages=true",
        "-dCompressFonts=true",
        "-dSubsetFonts=true",
        "-dNOPAUSE",
        "-dQUIET",
        "-dBATCH",
        f"-dPDFSETTINGS={quality}",
        f"-sOutputFile={output_path}",
        input_path,
    ]

    subprocess.run(command, check=True)

    return os.path.getsize(output_path)


if __name__ == "__main__":
    if len(sys.argv) < 4:
        print("Usage: python compress_pdf.py input.pdf output.pdf percent")
        sys.exit(1)

    input_path = sys.argv[1]
    output_path = sys.argv[2]
    percent = int(sys.argv[3])

    size = compress_pdf(input_path, output_path, percent)
    print(size)