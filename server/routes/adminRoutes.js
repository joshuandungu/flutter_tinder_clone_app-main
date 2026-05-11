const express = require('express');
const router = express.Router();
const User = require('../models/User'); // Assuming User model exists
const Category = require('../models/Category');
const auth = require('../middleware/auth');
const admin = require('../middleware/admin');

// --- Category Retrieval (Available to all logged-in users) ---
router.get('/categories', auth, async (req, res) => {
    try {
        const { type } = req.query;
        const filter = type ? { type } : {};
        const categories = await Category.find(filter);
        res.json(categories);
    } catch (error) {
        res.status(500).json({ error: error.message });
    }
});

// --- Restricted Admin Routes ---
// All routes below this line require the 'admin' role
router.use(auth, admin);

// --- User Management ---
router.get('/users', async (req, res) => {
    const users = await User.find().select('-password');
    res.json(users);
});

router.delete('/users/:id', async (req, res) => {
    await User.findByIdAndDelete(req.params.id);
    res.json({ message: 'User deleted successfully' });
});

router.patch('/users/:id/status', async (req, res) => {
    try {
        const { status } = req.body;
        const user = await User.findByIdAndUpdate(req.params.id, { status }, { new: true });
        if (!user) return res.status(404).json({ message: "User not found" });
        res.json(user);
    } catch (error) {
        res.status(500).json({ error: error.message });
    }
});

// --- Category Management (Interests, Hobbies, etc.) ---
router.post('/categories', async (req, res) => {
    const category = new Category(req.body);
    await category.save();
    res.status(201).json(category);
});

router.patch('/categories/:id', async (req, res) => {
    const category = await Category.findByIdAndUpdate(req.params.id, req.body, { new: true });
    res.json(category);
});

router.delete('/categories/:id', async (req, res) => {
    await Category.findByIdAndDelete(req.params.id);
    res.json({ message: 'Category deleted' });
});

module.exports = router;