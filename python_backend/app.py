from flask import Flask, request, send_file, jsonify
import os
import tempfile
import traceback
from compress_pdf import compress_pdf

app = Flask(__name__)


@app.route("/")
def home():
    return "ZipSutra PDF Compression API is running."


@app.route("/compress-pdf", methods=["POST"])
def compress_pdf_api():
    try:
        if "file" not in request.files:
            return jsonify({"error": "No file uploaded"}), 400

        uploaded_file = request.files["file"]
        percent = int(request.form.get("percent", 80))

        with tempfile.TemporaryDirectory() as temp_dir:
            input_path = os.path.join(temp_dir, "input.pdf")
            output_path = os.path.join(temp_dir, "output.pdf")

            uploaded_file.save(input_path)

            # Compress the PDF
            compress_pdf(input_path, output_path, percent)

            if not os.path.exists(output_path):
                return jsonify({"error": "Output PDF not created"}), 500

            return send_file(
                output_path,
                as_attachment=True,
                download_name="compressed.pdf",
                mimetype="application/pdf",
            )

    except Exception as e:
        return jsonify({
            "error": str(e),
            "traceback": traceback.format_exc(),
        }), 500


if __name__ == "__main__":
    app.run(debug=True)