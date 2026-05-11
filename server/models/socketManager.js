const Message = require('../models/Message');
const User = require('./User');

module.exports = (io) => {
    io.on('connection', async (socket) => {
        console.log('User connected:', socket.id);

        // Get userId passed from Flutter during connection
        const userId = socket.handshake.query.userId;

        if (userId) {
            // Join a personal room for the user to receive global notifications/message updates
            socket.join(userId);
            // Set user status to online in the database
            await User.findByIdAndUpdate(userId, { online: true });
            // Broadcast to other users that this user is now online
            socket.broadcast.emit('user_status_changed', { userId, online: true });
        }

        // User joins a specific conversation room
        socket.on('join_conversation', (conversationId) => {
            socket.join(conversationId);
            console.log(`Socket ${socket.id} joined room: ${conversationId}`);
        });

        // Call Signaling
        socket.on('call_user', (data) => {
            io.to(data.to).emit('incoming_call', {
                from: data.from,
                type: data.type,
                channelName: data.channelName
            });
        });

        // Typing Indicator Relay
        socket.on('typing', (data) => {
            const { conversationId, isTyping } = data;
            socket.to(conversationId).emit('user_typing', { isTyping });
        });

        // Mark messages as seen
        socket.on('mark_as_seen', async (data) => {
            const { conversationId, userId } = data;
            try {
                // Update all messages in this conversation where the current user is the receiver
                await Message.updateMany(
                    { conversationId, receiver: userId, isSeen: false },
                    { $set: { isSeen: true } }
                );
                // Notify the other user in the room
                socket.to(conversationId).emit('messages_seen', { conversationId, userId });
            } catch (error) {
                console.error("Error marking messages as seen:", error);
            }
        });

        // Unsend Message Logic
        socket.on('unsend_message', async (data) => {
            const { messageId, conversationId } = data;
            try {
                // 1. Delete from Database
                await Message.findByIdAndDelete(messageId);
                // 2. Broadcast removal to the room
                io.to(conversationId).emit('message_unsent', { messageId });
            } catch (error) {
                console.error("Error unsending message:", error);
            }
        });

        // Handling sending a message
        socket.on('send_message', async (data) => {
            const { conversationId, sender, receiver, text, messageType, mediaUrl, tempId } = data;

            try {
                const messagePayload = {
                    _id: new Date().getTime().toString(), // Temporary ID for immediate UI updates
                    tempId: tempId,
                    conversationId,
                    senderId: sender,
                    receiverId: receiver,
                    messageType: messageType || 'text',
                    mediaUrl: mediaUrl,
                    isSeen: false,
                    text: text,
                    createdAt: new Date()
                };

                // Broadcast to the specific conversation room
                io.to(conversationId).emit('receive_message', messagePayload);
                // Also notify the receiver's personal room to update their chat list preview
                io.to(receiver).emit('receive_message', messagePayload);
            } catch (error) {
                console.error("Error saving message:", error);
            }
        });

        socket.on('disconnect', async () => {
            console.log('User disconnected');
            if (userId) {
                // Set user status to offline in the database
                await User.findByIdAndUpdate(userId, { online: false });
                // Broadcast to other users that this user is now offline
                socket.broadcast.emit('user_status_changed', { userId, online: false });
            }
        });
    });
};