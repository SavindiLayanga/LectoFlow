const express = require('express');
const router = express.Router();

const {
    markAttendance,
    getAttendanceByClassAndDate,
    getAttendanceByStudent
} = require('../controllers/attendance_controller');

// Mark attendance
router.post('/', markAttendance);

// Get attendance by class and date
router.get('/class', getAttendanceByClassAndDate);

// Get attendance by student
router.get('/student/:studentId', getAttendanceByStudent);

module.exports = router;