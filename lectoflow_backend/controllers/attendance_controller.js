const Attendance = require('../models/attendance_model');
const Enrollment = require('../models/enrollment_model');

// Mark attendance
const markAttendance = async (req, res) => {
    try {
        const { studentId, classId, date, status } = req.body;

        if (!studentId || !classId || !date || !status) {
            return res.status(400).json({
                message: 'All fields are required'
            });
        }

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

        const attendanceDate = new Date(date);
        attendanceDate.setHours(0, 0, 0, 0);

        const attendance = await Attendance.create({
            studentId,
            classId,
            date: attendanceDate,
            status
        });

        res.status(201).json(attendance);

    } catch (error) {
        if (error.code === 11000) {
            return res.status(400).json({
                message: 'Attendance already marked for this student'
            });
        }

        res.status(500).json({
            message: error.message
        });
    }
};

// Get attendance by class and date
const getAttendanceByClassAndDate = async (req, res) => {
    try {
        const { classId, date } = req.query;

        const attendanceDate = new Date(date);
        attendanceDate.setHours(0, 0, 0, 0);

        const nextDate = new Date(attendanceDate);
        nextDate.setDate(nextDate.getDate() + 1);

        const attendance = await Attendance.find({
            classId,
            date: {
                $gte: attendanceDate,
                $lt: nextDate
            }
        }).populate('studentId', 'studentName studentId');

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
