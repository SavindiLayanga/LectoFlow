const express = require('express');

const router = express.Router();

const {
    getAllEnrollments,
    getEnrollmentsByStudent,
    addEnrollment,
    updateEnrollment,
    deleteEnrollment
} = require('../controllers/enrollment_controller');

// Get all enrollments
router.get('/', getAllEnrollments);

// Get enrollments by student
router.get('/student/:studentId', getEnrollmentsByStudent);

// Add new enrollment
router.post('/', addEnrollment);

// Update enrollment
router.put('/:id', updateEnrollment);

// Delete enrollment
router.delete('/:id', deleteEnrollment);

module.exports = router;
