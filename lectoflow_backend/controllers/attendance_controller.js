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

module.exports = {
    markAttendance,
    getAttendanceByClassAndDate,
    getAttendanceByStudent
};
