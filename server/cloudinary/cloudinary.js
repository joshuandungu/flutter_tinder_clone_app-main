const cloudinary = require('cloudinary').v2;
const path = require('path');

// Ensure environment variables are loaded from the 'config' folder
require('dotenv').config({ path: path.join(__dirname, '..', 'config', '.env') });

if (!process.env.CLOUDINARY_CLOUD_NAME || !process.env.CLOUDINARY_API_KEY || !process.env.CLOUDINARY_API_SECRET) {
    console.error('ERROR: Cloudinary environment variables are missing in server/config/.env. Uploads will fail.');
}

cloudinary.config({
    cloud_name: process.env.CLOUDINARY_CLOUD_NAME,
    api_key: process.env.CLOUDINARY_API_KEY,
    api_secret: process.env.CLOUDINARY_API_SECRET,
});

module.exports = cloudinary;