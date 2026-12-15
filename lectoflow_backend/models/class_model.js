const mongoose = require('mongoose');

const classSchema = new mongoose.Schema({
    className: {
        type: String,
        required: true
    },
    classId: {
        type: String,
        required: true,
        unique: true
    },
    studentsCount: {
        type: Number,
        default: 0
    },
    batchNumber: {
        type: String,
        required: true
    },
    hallNumber: {
        type: String,
        required: true
    },
    classDate: {
        type: String,
        required: true
    },
    startTime: {
        type: String,
        required: true
    },
    endTime: {
        type: String,
        required: true
    },
    dailyFee: {
        type: Number,
        required: true,
        default: 0
    },
});

const Class = mongoose.model('Class', classSchema);

module.exports = Class;
