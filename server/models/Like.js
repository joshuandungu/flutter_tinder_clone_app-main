const mongoose = require('mongoose');

const LikeSchema = new mongoose.Schema({
    sender: {
        type: mongoose.Schema.Types.ObjectId,
        ref: 'User',
        required: true
    },
    receiver: {
        type: mongoose.Schema.Types.ObjectId,
        ref: 'User',
        required: true
    },
    type: {
        type: String,
        enum: ['like', 'superlike'],
        default: 'like'
    },
    createdAt: {
        type: Date,
        default: Date.now
    }
});

// Compound index to prevent duplicate likes and optimize lookup
LikeSchema.index({ sender: 1, receiver: 1 }, { unique: true });

module.exports = mongoose.model('Like', LikeSchema);