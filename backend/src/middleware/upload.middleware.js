import multer from "multer";
import cloudinary from "../config/cloudinary.js";

class CloudinaryStorage {
  _handleFile(req, file, callback) {
    const upload = cloudinary.uploader.upload_stream(
      {
        folder: "notes-app",
        resource_type: "auto",
        allowed_formats: ["jpg", "jpeg", "png", "webp", "gif", "mp3", "wav", "m4a", "mp4", "webm", "mov"],
      },
      (error, result) => {
        if (error) {
          callback(error);
          return;
        }

        callback(null, {
          path: result.secure_url,
          filename: result.public_id,
          originalname: file.originalname,
          mimetype: file.mimetype,
          size: result.bytes,
          resource_type: result.resource_type,
          duration: result.duration || null,
        });
      },
    );

    file.stream.pipe(upload);
  }

  _removeFile(req, file, callback) {
    cloudinary.uploader
      .destroy(file.filename, { resource_type: file.resource_type })
      .then(() => callback(null))
      .catch(callback);
  }
}

const storage = new CloudinaryStorage();
const upload = multer({
  storage,
  limits: {
    fileSize: 100 * 1024 * 1024,
  },
});
export default upload;