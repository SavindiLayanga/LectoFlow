
const express = require('express');

const router = express.Router();

const {
    getAllStudents,
    getStudentById,
    addStudent,
    updateStudent,
    deleteStudent
} = require('../controllers/student_controller');

// Get all students
router.get('/', getAllStudents);

// Get one student
router.get('/:id', getStudentById);

// Add new student
router.post('/', addStudent);

// Update student
router.put('/:id', updateStudent);

// Delete student
router.delete('/:id', deleteStudent);

module.exports = router;
