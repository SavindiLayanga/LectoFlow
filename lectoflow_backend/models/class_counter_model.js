const mongoose = require('mongoose');

const classCounterSchema = new mongoose.Schema({
    _id: {
        type: String,
        required: true
    },
    seq: {
        type: Number,
        default: 0
    }
});

const ClassCounter = mongoose.model(
    'ClassCounter',
    classCounterSchema
);

module.exports = ClassCounter;
