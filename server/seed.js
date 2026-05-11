const mongoose = require('mongoose');
const User = require('./models/User');
const path = require('path');

// Ensure environment variables are loaded from the 'config' folder
require('dotenv').config({ path: path.join(__dirname, 'config', '.env') });

const MONGODB_URI = process.env.MONGODB_URI;

if (!MONGODB_URI || MONGODB_URI.includes("your_mongodb_atlas_connection_string_here")) {
    console.error('ERROR: MONGODB_URI is missing or contains placeholder text in server/config/.env');
    process.exit(1);
}

const seedUsers = [
    {
        firstName: "Sophiya",
        lastName: "Smith",
        name: "Sophiya Smith",
        email: "sophiya@example.com",
        username: "sophiya22",
        password: "password123",
        images: ["https://res.cloudinary.com/demo/image/upload/v1/tinder_clone/sophiya.jpg"],
        age: 22,
        interests: ["Music", "Travel", "Fashion"],
        likes: [],
        online: true,
        story: true,
        role: "user"
    },
    {
        firstName: "Ayo",
        lastName: "Tunde",
        name: "Ayo Tunde",
        email: "ayo@example.com",
        username: "ayo_dances",
        password: "password123",
        images: ["https://res.cloudinary.com/demo/image/upload/v1/tinder_clone/ayo.jpg"],
        age: 20,
        interests: ["Dancing", "Art", "Cooking"],
        likes: [],
        online: false,
        story: true,
        role: "user"
    },
    {
        firstName: "Krystal",
        lastName: "Vance",
        name: "Krystal Vance",
        email: "krystal@example.com",
        username: "krystal_v",
        password: "password123",
        images: ["https://res.cloudinary.com/demo/image/upload/v1/tinder_clone/krystal.jpg"],
        age: 24,
        interests: ["Fitness", "Gaming", "Movies"],
        likes: [],
        online: true,
        story: false,
        role: "user"
    },
    {
        firstName: "Angele",
        lastName: "Doe",
        name: "Angele Doe",
        email: "angele@example.com",
        username: "angele_write",
        password: "password123",
        images: ["https://res.cloudinary.com/demo/image/upload/v1/tinder_clone/angele.jpg"],
        age: 21,
        interests: ["Photography", "Writing"],
        likes: [],
        online: true,
        story: true,
        role: "user"
    }
];

async function seedDatabase() {
    try {
        await mongoose.connect(MONGODB_URI);
        console.log('Connected to MongoDB Atlas for seeding...');

        // Clear existing data
        // await User.deleteMany({});
        // console.log('Cleared existing users.');

        // Insert seed data
        await User.insertMany(seedUsers);
        console.log('Successfully seeded database with sample users!');
    } catch (err) {
        console.error('Error seeding database:', err);
    } finally {
        mongoose.connection.close();
    }
}

seedDatabase();