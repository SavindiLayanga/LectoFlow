require('dotenv').config();

const express = require('express');
const cors = require('cors');
const mongoose = require('mongoose');

const classRoutes = require('./routes/class_routes');
const studentRoutes = require('./routes/student_routes');
const enrollmentRoutes = require('./routes/enrollment_routes');
const attendanceRoutes = require('./routes/attendance_routes');
const feeRoutes = require('./routes/fee_routes');
const classSessionRoutes = require('./routes/class_session_routes');

const app = express();

app.use(cors());
app.use(express.json());

app.get('/', (req, res) => {
    res.send('LectoFlow Backend is running!');
});

app.use('/api/classes', classRoutes);
app.use('/api/students', studentRoutes);
app.use('/api/enrollments', enrollmentRoutes);
app.use('/api/attendance', attendanceRoutes);
app.use('/api/fees', feeRoutes);
app.use('/api/sessions', classSessionRoutes);

// Connect MongoDB
async function startServer() {
    try {
        await mongoose.connect(process.env.MONGO_URI);

        console.log('MongoDB connected successfully!');

        const PORT = process.env.PORT || 3000;

        app.listen(PORT, '0.0.0.0', () => {
            console.log(`Server running on port ${PORT}`);
        });

    } catch (error) {
        console.log('MongoDB connection failed!');
        console.log(error.message);
    }
}

startServer();
