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

// generate fee from attendance
const generateFee = async (req, res) => {
    try {
        const { studentId, classId, date } = req.body;

        if (!studentId || !classId || !date) {
            return res.status(400).json({
                message: 'Student ID, Class ID and date are required'
            });
        }

        const attendanceDate = new Date(`${date}T00:00:00+05:30`);
        const nextDate = new Date(attendanceDate);
        nextDate.setDate(nextDate.getDate() + 1);

        const attendance = await Attendance.findOne({
            studentId,
            classId,
            date: {
                $gte: attendanceDate,
                $lt: nextDate
            }
        });

        if (!attendance) {
            return res.status(404).json({
                message: 'Attendance not found'
            });
        }

        if (attendance.status !== 'Present') {
            return res.status(400).json({
                message: 'Fee cannot be generated for absent student'
            });
        }

        const classData = await Class.findById(classId);

        if (!classData) {
            return res.status(404).json({
                message: 'Class not found'
            });
        }

        const newFee = new Fee({
            studentId,
            classId,
            date: new Date(date),
            amount: classData.dailyFee
        });

        const savedFee = await newFee.save();

        res.status(201).json(savedFee);

    } catch (error) {
        if (error.code === 11000) {
            return res.status(400).json({
                message: 'Fee already generated for this student'
            });
        }

        res.status(500).json({ message: error.message });
    }
};

// update fee payment status
const updateFeeStatus = async (req, res) => {
    try {
        const updatedFee = await Fee.findByIdAndUpdate(
            req.params.id,
            { status: req.body.status },
            { new: true, runValidators: true }
        );

        if (!updatedFee) {
            return res.status(404).json({
                message: 'Fee not found'
            });
        }

        res.status(200).json(updatedFee);

    } catch (error) {
        res.status(400).json({ message: error.message });
    }
};

// get fees by student
const getFeesByStudent = async (req, res) => {
    try {
        const fees = await Fee.find({
            studentId: req.params.studentId
        })
            .populate('classId')
            .sort({ date: -1 });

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