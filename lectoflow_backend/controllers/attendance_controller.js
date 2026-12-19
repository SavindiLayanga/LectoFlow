const Attendance = require('../models/attendance_model');
const Enrollment = require('../models/enrollment_model');
const ClassSession = require('../models/class_session_model');

// Mark / update attendance (upsert)
const markAttendance = async (req, res) => {
    try {
        const { studentId, sessionId, status } = req.body;

        if (!studentId || !sessionId || !status) {
            return res.status(400).json({
                message: 'Student ID, Session ID and status are required'
            });
        }

        if (!['Present', 'Absent'].includes(status)) {
            return res.status(400).json({
                message: 'Invalid attendance status'
            });
        }

        // Find session
        const session = await ClassSession.findById(sessionId);

        if (!session) {
            return res.status(404).json({
                message: 'Class session not found'
            });
        }

        if (session.status === 'Cancelled') {
            return res.status(400).json({
                message: 'Cannot mark attendance for a cancelled session'
            });
        }

        const classId = session.classId;

        // Check student enrollment
        const enrollment = await Enrollment.findOne({
            studentId,
            classId,
            status: 'Active'
        });

        if (!enrollment) {
            return res.status(404).json({
                message: 'Active enrollment not found'
            });
        }

        // Convert session date to Sri Lanka midnight
        const attendanceDate = new Date(
            `${session.date}T00:00:00+05:30`
        );

        const attendance = await Attendance.findOneAndUpdate(
            { studentId, sessionId },
            {
                studentId,
                classId,
                sessionId,
                date: attendanceDate,
                status
            },
            { new: true, upsert: true, runValidators: true, setDefaultsOnInsert: true }
        );

        res.status(200).json(attendance);

    } catch (error) {
        if (error.code === 11000) {
            // Race-condition fallback: update existing record
            try {
                const { studentId, sessionId, status } = req.body;
                const existing = await Attendance.findOneAndUpdate(
                    { studentId, sessionId },
                    { status },
                    { new: true }
                );
                if (existing) return res.status(200).json(existing);
            } catch (_) {}
            return res.status(400).json({
                message: 'Attendance already exists for this session'
            });
        }

        res.status(500).json({
            message: error.message
        });
    }
};

// Get attendance by session
const getAttendanceByClassAndDate = async (req, res) => {
    try {
        const { sessionId } = req.query;

        if (!sessionId) {
            return res.status(400).json({
                message: 'Session ID is required'
            });
        }

        const attendance = await Attendance.find({
            sessionId
        })
        .populate('studentId', 'studentName studentId')
        .populate('classId', 'className classId');

        res.status(200).json(attendance);

    } catch (error) {
        res.status(500).json({
            message: error.message
        });
    }
};

// Get attendance by student
const getAttendanceByStudent = async (req, res) => {
    try {
        const attendance = await Attendance.find({
            studentId: req.params.studentId
        })
        .populate('classId', 'className classId')
        .populate('sessionId')
        .sort({ date: -1 });

        res.status(200).json(attendance);

    } catch (error) {
        res.status(500).json({
            message: error.message
        });
    }
};

module.exports = {
    markAttendance,
    getAttendanceByClassAndDate,
    getAttendanceByStudent
};
