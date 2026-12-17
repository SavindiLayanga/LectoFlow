
const mongoose = require('mongoose');

const studentSchema = new mongoose.Schema({
    studentName: {
        type: String,
        required: [true, 'Student name is required'],
        trim: true
    },
    studentId: {
        type: String,
        required: true,
        unique: true
    },
    email: {
        type: String,
        required: [true, 'Email is required'],
        trim: true,
        lowercase: true,
        match: [
            /^[^\s@]+@[^\s@]+\.[^\s@]+$/,
            'Please enter a valid email address'
        ]
    },
    phoneNumber: {
        type: String,
        required: [true, 'Phone number is required'],
        trim: true,
        match: [
            /^\+?[0-9]{9,15}$/,
            'Please enter a valid phone number'
        ]
    },
    address: {
        type: String,
        required: [true, 'Address is required'],
        trim: true
    }
});

const Student = mongoose.model('Student', studentSchema);

module.exports = Student;
