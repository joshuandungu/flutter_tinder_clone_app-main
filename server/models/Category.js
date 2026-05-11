const mongoose = require('mongoose');

const categorySchema = new mongoose.Schema({
    name: {
        type: String,
        required: true,
        trim: true
    },
    type: {
        type: String,
        required: true,
        enum: ['interest', 'hobby', 'gender', 'looking_for', 'app_info']
    },
    value: String, // For app_info like 'version' or 'about'
    icon: String    // Optional icon name or URL
}, { timestamps: true });

module.exports = mongoose.model('Category', categorySchema);