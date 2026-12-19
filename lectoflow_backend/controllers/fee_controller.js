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

const getSessionAndDate = async (sessionId) => {
    const session = await ClassSession.findById(sessionId);
    if (!session) return { error: { status: 404, message: 'Class session not found' } };
    if (session.status === 'Cancelled') {
        return { error: { status: 400, message: 'Fee cannot be generated for a cancelled session' } };
    }
    const feeDate = new Date(`${session.date}T00:00:00+05:30`);
    return { session, feeDate };
};

// Generate / upsert fee from attendance
const generateFee = async (req, res) => {
    try {
        const { studentId, sessionId, status } = req.body;

        if (!studentId || !sessionId) {
            return res.status(400).json({
                message: 'Student ID and Session ID are required'
            });
        }

        const { session, feeDate, error } = await getSessionAndDate(sessionId);
        if (error) return res.status(error.status).json({ message: error.message });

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
            return res.status(404).json({ message: 'Class not found' });
        }

        const feeStatus = status === 'Paid' ? 'Paid' : 'Unpaid';

        const savedFee = await Fee.findOneAndUpdate(
            { studentId, sessionId },
            {
                studentId,
                classId,
                sessionId,
                date: feeDate,
                amount: classData.dailyFee,
                status: feeStatus
            },
            { new: true, upsert: true, runValidators: true, setDefaultsOnInsert: true }
        );

        res.status(200).json(savedFee);

    } catch (error) {
        if (error.code === 11000) {
            try {
                const { studentId, sessionId, status } = req.body;
                const existing = await Fee.findOneAndUpdate(
                    { studentId, sessionId },
                    { status: status === 'Paid' ? 'Paid' : 'Unpaid' },
                    { new: true }
                );
                if (existing) return res.status(200).json(existing);
            } catch (_) {}
        }
        res.status(500).json({
            message: error.message
        });
    }
};

// Delete/remove fee for absent student (no fee charged)
const deleteFeeForSession = async (req, res) => {
    try {
        const { studentId, sessionId } = req.query;
        if (!studentId || !sessionId) {
            return res.status(400).json({ message: 'Student ID and Session ID are required' });
        }
        await Fee.findOneAndDelete({ studentId, sessionId });
        return res.status(200).json({ message: 'Fee removed' });
    } catch (error) {
        res.status(500).json({ message: error.message });
    }
};

// Get fees by session
const getFeesBySession = async (req, res) => {
    try {
        const { sessionId } = req.query;
        if (!sessionId) return res.status(400).json({ message: 'Session ID is required' });
        const fees = await Fee.find({ sessionId })
            .populate('studentId', 'studentName studentId')
            .populate('classId', 'className classId');
        res.status(200).json(fees);
    } catch (error) {
        res.status(500).json({ message: error.message });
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
    deleteFeeForSession,
    getFeesBySession,
    updateFeeStatus,
    getFeesByStudent
};
