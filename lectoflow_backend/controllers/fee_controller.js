const Fee = require('../models/fee_model');
const Attendance = require('../models/attendance_model');
const Class = require('../models/class_model');

//get all fees
const getAllFees = async (req, res) => {
    try {
        const fees = await Fee.find()
            .populate('studentId')
            .populate('classId');

        res.status(200).json(fees);

    } catch (error) {
        res.status(500).json({ message: error.message });
    }
};


module.exports = {
    getAllFees,
    generateFee,
    updateFeeStatus,
    getFeesByStudent
};