const express = require('express');

const router = express.Router();

const {
    getNextClassId,
    getAllClasses,
    getClassById,
    getClassByClassId,
    addClass,
    updateClass,
    deleteClass
} = require('../controllers/class_controller');

// Get next Class ID
router.get('/next-id', getNextClassId);

// Get all classes
router.get('/', getAllClasses);

// Get class by Class ID
router.get('/id/:classId', getClassByClassId);

// Get one class by MongoDB ID
router.get('/:id', getClassById);

// Add new class
router.post('/', addClass);

// Update class
router.put('/:id', updateClass);

// Delete class
router.delete('/:id', deleteClass);

module.exports = router;
