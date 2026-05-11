const mongoose = require('mongoose');
const bcrypt = require('bcryptjs');

const UserSchema = new mongoose.Schema({
    firstName: { type: String, required: true },
    lastName: { type: String, required: true },
    email: { type: String, required: true, unique: true },
    username: { type: String, required: true, unique: true },
    name: { type: String }, // Display name (can be firstName)
    password: { type: String, required: true },
    images: { type: [String], default: [] }, // Array of Cloudinary URLs
    age: { type: Number },
    interests: [{ type: String }], // e.g., ['Music', 'Art']
    lookingFor: { type: String }, // e.g., 'Long-term partner'
    location: { type: String, default: '' },
    hobbies: [{ type: String }],
    work: { type: String, default: '' },
    gender: { type: String, default: '' },
    interestedIn: { type: String, default: '' },
    likes: [{ type: String }],
    dislikes: [{ type: String }],
    role: { type: String, enum: ['user', 'admin'], default: 'user' },
    status: { type: String, enum: ['active', 'suspended'], default: 'active' },
    online: { type: Boolean, default: false },
    story: { type: Boolean, default: false },
    createdAt: { type: Date, default: Date.now }
});

// Hash password before saving
UserSchema.pre('save', async function (next) {
    if (!this.isModified('password')) return next();
    this.password = await bcrypt.hash(this.password, 10);
    next();
});

// Method to compare password
UserSchema.methods.comparePassword = async function (candidatePassword) {
    return await bcrypt.compare(candidatePassword, this.password);
};

module.exports = mongoose.model('User', UserSchema);