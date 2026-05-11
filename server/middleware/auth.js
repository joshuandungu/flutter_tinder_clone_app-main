const jwt = require('jsonwebtoken');

const auth = async (req, res, next) => {
    try {
        // Get the token from the Authorization header
        const token = req.header('Authorization')?.replace('Bearer ', '');

        if (!token) {
            return res.status(401).json({ error: 'No token provided, authorization denied.' });
        }

        // Verify the token
        // Note: This must match the secret used in your login route (userRoutes.js)
        const decoded = jwt.verify(token, process.env.JWT_SECRET || 'your_jwt_secret');

        // Add user info to the request object
        req.user = decoded;
        next();
    } catch (err) {
        res.status(401).json({ error: 'Token is not valid' });
    }
};

module.exports = auth;