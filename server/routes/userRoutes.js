const express = require('express');
const router = express.Router();
const jwt = require('jsonwebtoken');
const User = require('../models/User');
const Message = require('../models/Message');
const Notification = require('../models/Notification');
const Like = require('../models/Like');
const auth = require('../middleware/auth');
// Ensure this matches your actual file location. 
// If cloudinary.js is in the server root, use:
const cloudinary = require('../cloudinary/cloudinary');
const multer = require('multer');
const { CloudinaryStorage } = require('multer-storage-cloudinary');
const { RtcTokenBuilder, RtcRole } = require('agora-access-token');

// Configure Cloudinary Storage for Multer
const storage = new CloudinaryStorage({
    cloudinary: cloudinary,
    params: {
        folder: 'tinder_clone_profiles',
        allowed_formats: ['jpg', 'png', 'jpeg'],
        transformation: [{ width: 1000, height: 1000, crop: 'limit' }]
    },
});

const upload = multer({ storage: storage }).array('images', 10); // Increased limit to 10

// GET: Fetch users for the explore screen
router.get('/explore', auth, async (req, res) => {
    try {
        const userId = req.user.id;
        // Modified to fetch all users except the currently authenticated user.
        // This ensures the Explore feed always has content by ignoring previous swipe actions (likes/dislikes).
        const users = await User.find({ _id: { $ne: userId } }).sort({ createdAt: -1 });

        res.json(users);
    } catch (err) {
        console.error("Explore Error:", err.message);
        res.status(500).json({ message: err.message });
    }
});

// GET: Fetch all conversations (matches + last message) for the current user
router.get('/conversations', auth, async (req, res) => {
    try {
        const userId = req.user.id;
        const user = await User.findById(userId);
        if (!user) return res.status(404).json({ message: "User not found" });

        // Find users who are in this user's likes AND who have this user in their likes
        const matches = await User.find({
            _id: { $in: user.likes },
            likes: userId
        });

        const conversations = await Promise.all(matches.map(async (match) => {
            const lastMessage = await Message.findOne({
                $or: [
                    { sender: userId, receiver: match._id },
                    { sender: match._id, receiver: userId }
                ]
            }).sort({ createdAt: -1 });

            return { user: match, lastMessage };
        }));

        res.json(conversations);
    } catch (err) {
        res.status(500).json({ message: err.message });
    }
});

// GET: Fetch a single user profile
router.get('/:id', auth, async (req, res) => {
    try {
        const user = await User.findById(req.params.id);
        if (!user) return res.status(404).json({ message: "User not found" });
        res.json(user);
    } catch (err) {
        res.status(500).json({ message: err.message });
    }
});

// GET: Fetch mutual matches
router.get('/matches/:userId', auth, async (req, res) => {
    try {
        const user = await User.findById(req.params.userId);
        if (!user) return res.status(404).json({ message: "User not found" });

        // Find users who are in this user's likes AND who have this user in their likes
        const matches = await User.find({
            _id: { $in: user.likes },
            likes: req.params.userId
        });
        res.json(matches);
    } catch (err) {
        res.status(500).json({ message: err.message });
    }
});

// GET: Fetch messages between current user and target user
router.get('/messages/:targetId', auth, async (req, res) => {
    try {
        const messages = await Message.find({
            $or: [
                { sender: req.user.id, receiver: req.params.targetId },
                { sender: req.params.targetId, receiver: req.user.id }
            ]
        }).sort({ createdAt: 1 });
        res.json(messages);
    } catch (err) {
        res.status(500).json({ message: err.message });
    }
});

// POST: Save a new message to the database
router.post('/messages', auth, async (req, res) => {
    try {
        const { receiver, text, messageType, mediaUrl, conversationId } = req.body;
        const newMessage = new Message({
            conversationId,
            sender: req.user.id, // Use ID from auth middleware for security
            receiver,
            text,
            messageType: messageType || 'text',
            mediaUrl
        });
        await newMessage.save();

        // Create a notification for the receiver
        const notification = new Notification({
            user: receiver,
            fromUser: req.user.id,
            title: "New Message",
            body: messageType === 'image'
                ? "📷 Photo"
                : (messageType === 'video'
                    ? "🎥 Video"
                    : text),
            type: 'message'
        });
        await notification.save();

        res.status(201).json(newMessage);
    } catch (err) {
        res.status(400).json({ message: err.message });
    }
});

// POST: Create a new user with an image upload
router.post('/', async (req, res) => {
    try {
        const { role, ...safeBody } = req.body; // Prevent role escalation
        const userData = {
            ...safeBody,
            name: `${req.body.firstName || ''} ${req.body.lastName || ''}`.trim()
        };
        const user = new User(userData);
        const newUser = await user.save();
        res.status(201).json(newUser);
    } catch (err) {
        res.status(400).json({ message: err.message });
    }
});

// POST: Login
router.post('/login', async (req, res) => {
    const { email, password } = req.body;
    try {
        const user = await User.findOne({ email });
        if (!user) return res.status(400).json({ message: "Invalid email or password." });

        const validPassword = await user.comparePassword(password);
        if (!validPassword) return res.status(400).json({ message: "Invalid email or password." });

        const token = jwt.sign(
            { id: user._id, email: user.email, role: user.role },
            process.env.JWT_SECRET || 'your_jwt_secret',
            { expiresIn: '1d' }
        );

        res.json({ user, token });
    } catch (err) {
        res.status(500).json({ message: err.message });
    }
});

// PATCH: Update user profile
router.patch('/:id', auth, async (req, res) => {
    upload(req, res, async (err) => {
        if (err) {
            return res.status(400).json({
                message: `Upload Error: ${err.message || err.toString() || 'Unknown upload error'}`
            });
        }
        try {
            const { role, ...safeBody } = req.body; // Prevent role escalation
            const updateData = { ...safeBody };

            // Ensure age is a number or removed if empty
            if (updateData.age === '' || updateData.age === 'null') delete updateData.age;

            if (req.files) updateData.images = req.files.map(file => file.path);

            // Safely parse JSON arrays
            ['interests', 'hobbies'].forEach(field => {
                if (req.body[field]) {
                    try {
                        updateData[field] = typeof req.body[field] === 'string'
                            ? JSON.parse(req.body[field])
                            : req.body[field];
                    } catch (e) {
                        console.error(`Failed to parse ${field}:`, e.message);
                    }
                }
            });

            const updatedUser = await User.findByIdAndUpdate(req.params.id, updateData, { new: true });
            if (!updatedUser) return res.status(404).json({ message: "User not found" });
            res.json(updatedUser);
        } catch (dbError) {
            res.status(400).json({ message: `Database Error: ${dbError.message}` });
        }
    });
});

// POST: Swipe Action (Like or Pass)
router.post('/swipe', auth, async (req, res) => {
    try {
        const userId = req.user.id;
        const { targetId, action } = req.body;
        const user = await User.findById(userId);
        if (!user) return res.status(404).json({ message: "User not found" });

        if (action === 'like' || action === 'superlike') {
            if (!user.likes.includes(targetId)) {
                // Persist the interaction in the Like collection
                const newLike = new Like({
                    sender: userId,
                    receiver: targetId,
                    type: action
                });
                await newLike.save();

                user.likes.push(targetId);
                // Remove from dislikes if they were previously passed on
                user.dislikes = user.dislikes.filter(id => id !== targetId);
                await user.save();

                // Check for mutual match
                const targetUser = await User.findById(targetId);
                if (!targetUser) return res.status(404).json({ message: "Target user not found" });

                // Expanded Matching Logic:
                // 1. Traditional Mutual Like
                const isMutualLike = targetUser.likes.includes(userId);

                // 2. Attribute Matching
                const commonHobby = user.hobbies.find(h => targetUser.hobbies.includes(h));
                const commonInterest = user.interests.find(i => targetUser.interests.includes(i));
                const sameWork = user.work && user.work === targetUser.work;
                const sameAge = user.age && user.age === targetUser.age;
                const sameLocation = user.location && user.location === targetUser.location;
                const sameLookingFor = user.lookingFor && user.lookingFor === targetUser.lookingFor;
                const sameGender = user.gender && user.gender === targetUser.gender;

                if (isMutualLike || commonHobby || commonInterest || sameWork || sameAge || sameLocation || sameLookingFor || sameGender || action === 'superlike') {
                    let matchReason = `It's a Match with ${targetUser.name}!`;

                    if (commonHobby) matchReason = `Match! You both love ${commonHobby}!`;
                    else if (commonInterest) matchReason = `Match! You both are interested in ${commonInterest}!`;
                    else if (sameWork) matchReason = `Match! You both work as ${user.work}!`;
                    else if (sameLocation) matchReason = `Match! You both live in ${user.location}!`;
                    else if (action === 'superlike') matchReason = `Match! You Super Liked ${targetUser.name}!`;
                    else if (isMutualLike) matchReason = `Match! You both liked each other!`;
                    else if (sameAge) matchReason = `Match! You are both ${user.age} years old!`;

                    // To ensure both users see each other in their "Matches" list,
                    // we make the "like" mutual in the database automatically.
                    if (!targetUser.likes.includes(userId)) {
                        targetUser.likes.push(userId);
                        await targetUser.save();
                    }

                    // Create Notifications for both users
                    const notifForUser = new Notification({
                        user: userId,
                        fromUser: targetId,
                        title: "It's a Match!",
                        body: matchReason,
                        type: 'match'
                    });
                    const notifForTarget = new Notification({
                        user: targetId,
                        fromUser: userId,
                        title: "It's a Match!",
                        body: `Match! You connected with ${user.name}!`,
                        type: 'match'
                    });
                    await Promise.all([notifForUser.save(), notifForTarget.save()]);

                    return res.json({ message: "Match!", isMatch: true, reason: matchReason });
                }
            }
        } else if (action === 'pass') {
            if (!user.dislikes.includes(targetId)) {
                user.dislikes.push(targetId);
                // Ensure they aren't in likes if passed on
                user.likes = user.likes.filter(id => id !== targetId);
                await user.save();
            }
        }
        res.json({ isMatch: false });
    } catch (err) {
        res.status(500).json({ message: err.message });
    }
});

// GET: Fetch users who liked the current user
router.get('/who-liked-me', auth, async (req, res) => {
    try {
        const userId = req.user.id;
        const currentUser = await User.findById(userId);
        if (!currentUser) return res.status(404).json({ message: "User not found" });

        // Query the Like model to get rich data about potential matches
        const likes = await Like.find({
            receiver: userId,
            sender: { $nin: [...currentUser.likes, ...currentUser.dislikes, userId] }
        }).populate('sender').sort({ createdAt: -1 });

        // Map to user objects and include metadata (likeType) for the UI
        const users = likes.map(l => {
            if (!l.sender) return null;
            const user = l.sender.toObject();
            user.likeType = l.type;
            return user;
        }).filter(u => u !== null);

        res.json(users);
    } catch (err) {
        res.status(500).json({ message: err.message });
    }
});

// GET: Fetch notifications for the current user
router.get('/notifications/all', auth, async (req, res) => {
    try {
        const notifications = await Notification.find({ user: req.user.id })
            .populate('fromUser', 'name img images')
            .sort({ createdAt: -1 });

        res.json(notifications);
    } catch (err) {
        res.status(500).json({ message: err.message });
    }
});

// DELETE: Delete user account
router.delete('/:id', auth, async (req, res) => {
    try {
        // Ensure user is deleting their own account
        if (req.user.id !== req.params.id) {
            return res.status(403).json({ message: "Access denied. You can only delete your own account." });
        }
        const user = await User.findByIdAndDelete(req.params.id);
        if (!user) return res.status(404).json({ message: "User not found" });
        res.json({ message: "Account deleted successfully" });
    } catch (err) {
        res.status(500).json({ message: err.message });
    }
});

// POST: Upload chat media (Images/Videos)
router.post('/chat/media', auth, (req, res) => {
    upload(req, res, async (err) => {
        if (err) return res.status(400).json({ message: `Upload Error: ${err.message}` });
        if (req.files && req.files.length > 0) {
            return res.status(201).json({ url: req.files[0].path });
        }
        res.status(400).json({ message: "No file uploaded" });
    });
});

// GET: Generate Agora Token for Voice/Video Call
router.get('/call/token', auth, (req, res) => {
    const channelName = req.query.channelName;
    if (!channelName) {
        return res.status(400).json({ message: 'channelName is required' });
    }

    const uid = req.query.uid || 0;
    const role = RtcRole.PUBLISHER;
    const expirationTimeInSeconds = 3600; // 1 hour
    const currentTimestamp = Math.floor(Date.now() / 1000);
    const privilegeExpiredTs = currentTimestamp + expirationTimeInSeconds;

    const appId = process.env.AGORA_APP_ID;
    const appCertificate = process.env.AGORA_APP_CERTIFICATE;

    if (!appId || !appCertificate || appId === 'your_agora_app_id') {
        return res.status(500).json({ message: 'Agora credentials are not configured on the server' });
    }

    const token = RtcTokenBuilder.buildTokenWithUid(
        appId,
        appCertificate,
        channelName,
        uid,
        role,
        privilegeExpiredTs
    );

    res.json({ token });
});

module.exports = router;