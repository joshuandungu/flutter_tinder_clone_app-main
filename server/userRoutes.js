const express = require('express');
const router = express.Router();
const User = require('./User');
const cloudinary = require('./cloudinary');
const multer = require('multer');
const { CloudinaryStorage } = require('multer-storage-cloudinary');

// Configure Cloudinary Storage for Multer
const storage = new CloudinaryStorage({
    cloudinary: cloudinary,
    params: {
        folder: 'tinder_clone_profiles',
        allowed_formats: ['jpg', 'png', 'jpeg'],
        transformation: [{ width: 1000, height: 1000, crop: 'limit' }]
    },
});

const upload = multer({ storage: storage });

// GET: Fetch users for the explore screen
router.get('/explore', async (req, res) => {
    try {
        const users = await User.find().sort({ createdAt: -1 });
        res.json(users);
    } catch (err) {
        res.status(500).json({ message: err.message });
    }
});

// POST: Create a new user with an image upload
router.post('/', upload.single('img'), async (req, res) => {
    const userData = {
        ...req.body,
        // If a file was uploaded, use the Cloudinary URL. 
        // Otherwise, fall back to the img string in body (useful for seeding).
        img: req.file ? req.file.path : req.body.img
    };
    const user = new User(userData);
    try {
        const newUser = await user.save();
        res.status(201).json(newUser);
    } catch (err) {
        res.status(400).json({ message: err.message });
    }
});

// POST: Login (Simple by name for this clone)
router.post('/login', async (req, res) => {
    const { name, password } = req.body;
    try {
        const user = await User.findOne({ name: name, password: password });
        if (!user) return res.status(404).json({ message: "User not found" });
        res.json(user);
    } catch (err) {
        res.status(500).json({ message: err.message });
    }
});

// POST: Swipe Action (Like or Pass)
router.post('/swipe', async (req, res) => {
    const { userId, targetId, action } = req.body;
    try {
        const user = await User.findById(userId);
        if (!user) return res.status(404).json({ message: "User not found" });

        if (action === 'like') {
            if (!user.likes.includes(targetId)) {
                user.likes.push(targetId);
                await user.save();

                // Check for mutual match
                const targetUser = await User.findById(targetId);
                if (targetUser && targetUser.likes.includes(userId)) {
                    return res.json({ message: "Match!", isMatch: true });
                }
            }
        } else {
            user.dislikes.push(targetId);
            await user.save();
        }
        res.json({ isMatch: false });
    } catch (err) {
        res.status(500).json({ message: err.message });
    }
});

module.exports = router;