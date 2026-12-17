
const Fee = require('../models/fee_model');
const Attendance = require('../models/attendance_model');
const Class = require('../models/class_model');
const ClassSession = require('../models/class_session_model');

// Get all fees
const getAllFees = async (req, res) => {
    try {
        const fees = await Fee.find()
            .populate('studentId')
            .populate('classId')
            .populate('sessionId')
            .sort({ date: -1 });

        res.status(200).json(fees);

    } catch (error) {
        res.status(500).json({
            message: error.message
        });
    }
};

// Generate fee from attendance
const generateFee = async (req, res) => {
    try {
        const { studentId, sessionId } = req.body;

        if (!studentId || !sessionId) {
            return res.status(400).json({
                message: 'Student ID and Session ID are required'
            });
        }

        // Find class session
        const session = await ClassSession.findById(sessionId);

        if (!session) {
            return res.status(404).json({
                message: 'Class session not found'
            });
        }

        if (session.status === 'Cancelled') {
            return res.status(400).json({
                message: 'Fee cannot be generated for a cancelled session'
            });
        }

        const classId = session.classId;

        // Find attendance for this session
        const attendance = await Attendance.findOne({
            studentId,
            sessionId
        });

        if (!attendance) {
            return res.status(404).json({
                message: 'Attendance not found for this session'
            });
        }

        if (attendance.status !== 'Present') {
            return res.status(400).json({
                message: 'Fee cannot be generated for absent student'
            });
        }

        // Find class details
        const classData = await Class.findById(classId);

        if (!classData) {
            return res.status(404).json({
                message: 'Class not found'
            });
        }

        if (classData.dailyFee <= 0) {
            return res.status(400).json({
                message: 'Daily fee is not configured for this class'
            });
        }

        // Convert session date to Sri Lanka midnight
        const feeDate = new Date(
            `${session.date}T00:00:00+05:30`
        );

        // Create fee
        const newFee = new Fee({
            studentId,
            classId,
            sessionId,
            date: feeDate,
            amount: classData.dailyFee
        });

        const savedFee = await newFee.save();

        res.status(201).json(savedFee);

    } catch (error) {
        if (error.code === 11000) {
            return res.status(400).json({
                message: 'Fee already generated for this session'
            });
        }

        res.status(500).json({
            message: error.message
        });
    }
};

// Update fee payment status
const updateFeeStatus = async (req, res) => {
    try {
        const { status } = req.body;

        if (!['Paid', 'Unpaid'].includes(status)) {
            return res.status(400).json({
                message: 'Invalid fee status'
            });
        }

        const updatedFee = await Fee.findByIdAndUpdate(
            req.params.id,
            { status },
            { new: true, runValidators: true }
        );

        if (!updatedFee) {
            return res.status(404).json({
                message: 'Fee not found'
            });
        }

        res.status(200).json(updatedFee);

    } catch (error) {
        res.status(400).json({
            message: error.message
        });
    }
};

// Get fees by student
const getFeesByStudent = async (req, res) => {
    try {
        const fees = await Fee.find({
            studentId: req.params.studentId
        })
            .populate('classId')
            .populate('sessionId')
            .sort({ date: -1 });

        res.status(200).json(fees);

    } catch (error) {
        res.status(500).json({
            message: error.message
        });
    }
};

module.exports = {
    getAllFees,
    generateFee,
    updateFeeStatus,
    getFeesByStudent
};
